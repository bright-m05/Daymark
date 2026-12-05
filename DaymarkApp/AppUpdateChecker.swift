import SwiftUI
import UIKit
import DaymarkCore

@MainActor @Observable
final class AppUpdateChecker {
    private(set) var isChecking = false
    private(set) var message: String?
    private(set) var downloadURL: URL?
    private(set) var domesticDownloadURL: URL?
    private(set) var backupDownloadURL: URL?
    private(set) var showReleases = false

    func check() async {
        guard !isChecking else { return }
        isChecking = true
        message = nil
        downloadURL = nil
        domesticDownloadURL = nil
        backupDownloadURL = nil
        showReleases = false
        // Metadata falls back sequentially; download routes race in parallel.
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 3
        configuration.timeoutIntervalForResource = 4
        let session = URLSession(configuration: configuration)
        defer { isChecking = false; session.invalidateAndCancel() }
        do {
            guard let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
                throw AppReleaseError.invalidVersion
            }
            guard let update = try await latestUpdate(current: current, session: session) else {
                message = l("当前已是最新版本。", "You're up to date.")
                return
            }
            downloadURL = update.primaryDownloadURL
            domesticDownloadURL = update.domesticDownloadURL
            backupDownloadURL = update.backupDownloadURL
            guard let selectedURL = await AppUpdate.firstReachable([
                update.primaryDownloadURL, update.domesticDownloadURL, update.backupDownloadURL
            ], probe: { url in await Self.isReachable(url, session: session) }) else {
                message = l("发现新版本 \(update.version)，但下载线路暂时无法连接。可尝试备用下载或稍后重试。", "Version \(update.version) is available, but the downloads aren't reachable. Try the backup download or retry later.")
                return
            }
            // Manual download must use the same verified route as SideStore.
            downloadURL = selectedURL
            let installURL = update.sideStoreURL(for: selectedURL)
            guard UIApplication.shared.canOpenURL(installURL) else {
                message = l("发现新版本 \(update.version)。请下载 IPA 并在 SideStore 中安装。", "Version \(update.version) is available. Download the IPA and install it with SideStore.")
                return
            }
            let opened = await UIApplication.shared.open(installURL, options: [:])
            message = opened
                ? l("已交给 SideStore 下载并安装 \(update.version)，请在 SideStore 中确认结果。下载失败时可返回使用备用下载。", "Sent version \(update.version) to SideStore to download and install. Check the result there; return to the backup download if needed.")
                : l("无法打开 SideStore，请下载 IPA 后手动安装。", "Couldn't open SideStore. Download the IPA to install it manually.")
        } catch AppReleaseError.missingAsset {
            message = l("新版本的安装包尚未就绪，请稍后重试。", "The new release's IPA isn't ready yet. Try again later.")
            showReleases = true
        } catch {
            message = l("暂时无法检查更新，主线路和备用线路均不可用，请稍后重试。", "Couldn't check for updates on any source. Try again later.")
            showReleases = true
        }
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
