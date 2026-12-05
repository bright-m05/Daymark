import SwiftUI
import UIKit
import DaymarkCore

@MainActor @Observable
final class AppUpdateChecker {
    private(set) var isChecking = false
    private(set) var message: String?
    private(set) var downloadURL: URL?
    private(set) var showReleases = false

    func check() async {
        guard !isChecking else { return }
        isChecking = true
        message = nil
        downloadURL = nil
        showReleases = false
        defer { isChecking = false }
        do {
            var request = URLRequest(url: AppRelease.latestURL)
            request.timeoutInterval = 20
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("Daymark-iOS", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let response = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            switch response.statusCode {
            case 200: break
            case 404:
                message = l("暂未找到公开版本，请稍后重试。", "No public release is available yet. Try again later.")
                showReleases = true
                return
            case 403, 429:
                message = l("检查过于频繁，请稍后重试。", "The release service is busy or rate limited. Try again later.")
                showReleases = true
                return
            default: throw URLError(.badServerResponse)
            }
            let release = try JSONDecoder().decode(AppRelease.self, from: data)
            guard let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
                throw AppReleaseError.invalidVersion
            }
            guard let update = try release.update(after: current) else {
                message = l("当前已是最新版本。", "You're up to date.")
                return
            }
            downloadURL = update.downloadURL
            guard UIApplication.shared.canOpenURL(update.sideStoreURL) else {
                message = l("发现新版本 \(update.version)。请下载 IPA 并在 SideStore 中安装。", "Version \(update.version) is available. Download the IPA and install it with SideStore.")
                return
            }
            let opened = await UIApplication.shared.open(update.sideStoreURL, options: [:])
            message = opened
                ? l("已交给 SideStore 下载并安装 \(update.version)，请在 SideStore 中确认安装结果。", "Sent version \(update.version) to SideStore to download and install. Check SideStore for the installation result.")
                : l("无法打开 SideStore，请下载 IPA 后手动安装。", "Couldn't open SideStore. Download the IPA to install it manually.")
        } catch AppReleaseError.missingAsset {
            message = l("新版本的安装包尚未就绪，请稍后重试。", "The new release's IPA isn't ready yet. Try again later.")
            showReleases = true
        } catch {
            message = l("暂时无法检查更新，请检查网络后重试。", "Couldn't check for updates. Check your connection and try again.")
            showReleases = true
        }
    }
}
