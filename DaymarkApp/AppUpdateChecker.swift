import SwiftUI
import UIKit
import DaymarkCore

@MainActor @Observable
final class AppUpdateChecker {
    private(set) var isChecking = false
    enum Result { case available, current, failed, delivered }
    private(set) var result: Result = .current
    private(set) var message = ""
    private(set) var pendingUpdate: AppUpdate?
    var title: String {
        switch result {
        case .available: l("发现新版本", "Update available")
        case .current: l("已是最新版本", "You're up to date")
        case .failed: l("暂时无法更新", "Update unavailable")
        case .delivered: l("继续安装", "Continue installation")
        }
    }
    func check() async {
        guard !isChecking else { return }
        isChecking = true; pendingUpdate = nil
        let session = makeSession()
        defer { isChecking = false; session.invalidateAndCancel() }
        do {
            guard let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else { throw AppReleaseError.invalidVersion }
            #if DEBUG
            // Deterministic native-alert acceptance states; no fixture can install an IPA.
            if ProcessInfo.processInfo.arguments.contains("-update-test-current") {
                result = .current; message = l("当前版本 \(current)。", "Current version: \(current)."); return
            }
            if ProcessInfo.processInfo.arguments.contains("-update-test-failed") { throw URLError(.notConnectedToInternet) }
            if ProcessInfo.processInfo.arguments.contains("-update-test-available") {
                let data = Data(#"{"tag_name":"v9.9.9","draft":false,"prerelease":false,"body":"优化侧栏导航与日历显示，修复编辑确认交互。","assets":[{"name":"Daymark-9.9.9-999.ipa","browser_download_url":"https://github.com/bright-m05/Daymark/releases/download/v9.9.9/Daymark-9.9.9-999.ipa"}]}"#.utf8)
                pendingUpdate = try JSONDecoder().decode(AppRelease.self, from: data).update(after: current)
            } else {
                pendingUpdate = try await latestUpdate(current: current, session: session)
            }
            #else
            pendingUpdate = try await latestUpdate(current: current, session: session)
            #endif
            if let update = pendingUpdate {
                result = .available
                message = l("Daymark \(update.version) 已可更新。选择更新后将检测可用下载线路，并交给 SideStore 安装。", "Daymark \(update.version) is available. Update will find a working download source and hand installation to SideStore.")
                if !update.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { message += "\n\n" + update.notes }
            } else {
                result = .current
                message = l("当前版本 \(current)。", "Current version: \(current).")
            }
        } catch {
            result = .failed
            message = l("暂时无法获取版本信息，请检查网络后重试。", "Couldn't retrieve release information. Check your connection and try again.")
        }
    }
    /// Called only by the user's affirmative Update action, never by check().
    func install() async {
        guard !isChecking, let update = pendingUpdate else { return }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-update-test-available") { return }
        #endif
        isChecking = true
        let session = makeSession()
        defer { isChecking = false; session.invalidateAndCancel() }
        guard let selectedURL = await AppUpdate.firstReachable([update.primaryDownloadURL, update.domesticDownloadURL, update.backupDownloadURL], probe: { url in await Self.isReachable(url, session: session) }) else {
            result = .failed; message = l("下载线路暂时无法连接，请稍后重试。", "No download source is reachable. Please retry later."); return
        }
        let installURL = update.sideStoreURL(for: selectedURL)
        let canInstall = UIApplication.shared.canOpenURL(installURL)
        let opened = await UIApplication.shared.open(canInstall ? installURL : selectedURL, options: [:])
        result = opened ? .delivered : .failed
        message = opened
            ? (canInstall ? l("已交给 SideStore，请在 SideStore 中确认安装。", "Sent to SideStore. Confirm the installation there.") : l("已打开安装包下载，请下载后在 SideStore 中安装。", "The IPA download is open. Install it with SideStore after downloading."))
            : l("无法打开下载，请稍后重试。", "Couldn't open the download. Please retry later.")
    }
    private func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 3
        configuration.timeoutIntervalForResource = 4
        return URLSession(configuration: configuration)
    }

    private func latestUpdate(current: String, session: URLSession) async throws -> AppUpdate? {
        var lastError: any Error = URLError(.badServerResponse)
        for url in [AppRelease.latestURL, AppRelease.domesticLatestURL, AppRelease.mirrorLatestURL] {
            do {
                var request = URLRequest(url: url)
                request.cachePolicy = .reloadIgnoringLocalCacheData
                request.setValue(url == AppRelease.latestURL ? "application/vnd.github+json" : "application/json", forHTTPHeaderField: "Accept")
                request.setValue("Daymark-iOS", forHTTPHeaderField: "User-Agent")
                let (data, response) = try await session.data(for: request)
                guard let response = response as? HTTPURLResponse, response.statusCode == 200 else {
                    throw URLError(.badServerResponse)
                }
                let release = try url == AppRelease.domesticLatestURL
                    ? AppRelease.decodeGitee(data)
                    : JSONDecoder().decode(AppRelease.self, from: data)
                return try release.update(after: current)
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    nonisolated private static func isReachable(_ url: URL, session: URLSession) async -> Bool {
        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        do {
            let (_, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse else { return false }
            return AppUpdate.acceptsDownloadResponse(statusCode: response.statusCode,
                                                     mimeType: response.mimeType,
                                                     finalURL: response.url)
        } catch { return false }
    }
}
