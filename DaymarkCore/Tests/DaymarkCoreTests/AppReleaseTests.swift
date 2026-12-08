import Foundation
import Testing
@testable import DaymarkCore

@Test func releaseVersionsCompareNumericallyAndRejectUnstableTags() throws {
    #expect(try AppVersion("1.10.0") > AppVersion("1.9.9"))
    #expect(try AppVersion("v1.6.0") == AppVersion("1.6.0"))
    for invalid in ["", "1", "1.6", "1..2", "1.2.3-beta.1", "1.2.3+4", "1.2.3.4", "-1.2.3", "1.02.3", "1.two.3"] {
        #expect(throws: AppReleaseError.self) { try AppVersion(invalid) }
    }
}

private func release(tag: String = "v1.7.0", draft: Bool = false, prerelease: Bool = false, name: String = "Daymark-1.7.0-7.ipa", url: String? = nil, assets: Bool = true) throws -> AppRelease {
    let payload: [String: Any] = ["tag_name": tag, "draft": draft, "prerelease": prerelease,
        "assets": assets ? [["name": name, "browser_download_url": url ?? "https://github.com/bright-m05/Daymark/releases/download/\(tag)/\(name)"]] : []]
    return try JSONDecoder().decode(AppRelease.self, from: JSONSerialization.data(withJSONObject: payload))
}

@Test func stableReleaseOnlyUpgradesAndRequiresAnAppAsset() throws {
    #expect(try release().update(after: "1.6.0")?.version == "1.7.0")
    #expect(try release(tag: "v1.6.0").update(after: "1.6.0") == nil)
    #expect(try release(tag: "v1.5.1").update(after: "1.6.0") == nil)
    #expect(throws: AppReleaseError.self) { try release(draft: true).update(after: "1.6.0") }
    #expect(throws: AppReleaseError.self) { try release(prerelease: true).update(after: "1.6.0") }
    #expect(throws: AppReleaseError.self) { try release(tag: "v1.7.0-beta").update(after: "1.6.0") }
    #expect(throws: AppReleaseError.self) { try release(assets: false).update(after: "1.6.0") }
    #expect(throws: AppReleaseError.self) { try release(name: "DaymarkWidget-1.7.0.ipa").update(after: "1.6.0") }
}

@Test func releaseDownloadMustBelongToExpectedRepositoryAndTag() throws {
    for url in [
        "http://github.com/bright-m05/Daymark/releases/download/v1.7.0/Daymark-1.7.0-7.ipa",
        "https://evil.example/bright-m05/Daymark/releases/download/v1.7.0/Daymark-1.7.0-7.ipa",
        "https://github.com/another/Daymark/releases/download/v1.7.0/Daymark-1.7.0-7.ipa",
        "https://github.com/bright-m05/Daymark/releases/download/v1.6.0/Daymark-1.7.0-7.ipa",
        "https://user@github.com/bright-m05/Daymark/releases/download/v1.7.0/Daymark-1.7.0-7.ipa",
        "https://github.com/bright-m05/Daymark/releases/download/v1.7.0/Daymark-1.7.0-7.ipa?redirect=evil"
    ] {
        #expect(throws: AppReleaseError.self) { try release(url: url).update(after: "1.6.0") }
    }
    let update = try #require(try release().update(after: "1.6.0"))
    let components = try #require(URLComponents(url: update.sideStoreURL, resolvingAgainstBaseURL: false))
    #expect(components.scheme == "sidestore")
    #expect(components.host == "install")
    #expect(components.queryItems == [URLQueryItem(name: "url", value: update.downloadURL.absoluteString)])
}

@Test func backupMirrorAcceptsOnlyFixedHostAndMatchingReleasePath() throws {
    let backup = "https://daymark-updates.white-bright.workers.dev/releases/v1.7.0/Daymark-1.7.0-7.ipa"
    let update = try #require(try release(url: backup).update(after: "1.6.0"))
    #expect(update.downloadURL.absoluteString == backup)
    #expect(update.backupDownloadURL == update.downloadURL)
    #expect(update.primaryDownloadURL.absoluteString == "https://github.com/bright-m05/Daymark/releases/download/v1.7.0/Daymark-1.7.0-7.ipa")
    let primary = try #require(try release().update(after: "1.6.0"))
    #expect(primary.backupDownloadURL == update.backupDownloadURL)
    #expect(URLComponents(url: update.sideStoreURL(for: update.backupDownloadURL), resolvingAgainstBaseURL: false)?.queryItems?.first?.value == backup)
    for invalid in [
        backup.replacingOccurrences(of: "https:", with: "http:"),
        backup.replacingOccurrences(of: "workers.dev", with: "workers.dev.evil.example"),
        backup.replacingOccurrences(of: "/v1.7.0/", with: "/v1.6.0/"),
        backup.replacingOccurrences(of: "/releases/", with: "/proxy/"),
        backup + "?url=https://evil.example", backup + "#fragment",
        backup.replacingOccurrences(of: "https://", with: "https://user@"),
        backup.replacingOccurrences(of: "workers.dev/", with: "workers.dev:443/")
    ] {
        #expect(throws: AppReleaseError.self) { try release(url: invalid).update(after: "1.6.0") }
    }
    #expect(try release(tag: "v1.5.1", url: backup).update(after: "1.6.0") == nil)
}

@Test func downloadPreflightRejectsHTMLAndUnexpectedRedirects() {
    let mirror = URL(string: "https://daymark-updates.white-bright.workers.dev/releases/v1.7.0/Daymark-1.7.0-7.ipa")!
    #expect(AppUpdate.acceptsDownloadResponse(statusCode: 200, mimeType: "application/octet-stream", finalURL: mirror))
    #expect(AppUpdate.acceptsDownloadResponse(statusCode: 200, mimeType: "application/octet-stream", finalURL: URL(string: "https://release-assets.githubusercontent.com/github-production-release-asset/123?signature=abc")))
    for mime in ["text/html", "text/plain", "application/json", nil] {
        #expect(!AppUpdate.acceptsDownloadResponse(statusCode: 200, mimeType: mime, finalURL: mirror))
    }
    for code in [204, 301, 403, 404, 429, 500] {
        #expect(!AppUpdate.acceptsDownloadResponse(statusCode: code, mimeType: "application/octet-stream", finalURL: mirror))
    }
    for url in ["http://github.com/file", "https://evil.example/file", "https://github.com.evil.example/file", "https://user@github.com/file"] {
        #expect(!AppUpdate.acceptsDownloadResponse(statusCode: 200, mimeType: "application/octet-stream", finalURL: URL(string: url)))
    }
}

@Test func giteeAdapterRequiresStableMetadataAndExactRepositoryAsset() throws {
    func payload(url: String = "https://gitee.com/bright-work/daymark-releases/releases/download/v1.7.0/Daymark-1.7.0-7.ipa", prerelease: Bool = false) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["tag_name": "v1.7.0", "prerelease": prerelease,
            "assets": [["name": "Daymark-1.7.0-7.ipa", "browser_download_url": url]]])
    }
    let data = try payload()
    #expect(throws: (any Error).self) { try JSONDecoder().decode(AppRelease.self, from: data) }
    let update = try #require(try AppRelease.decodeGitee(data).update(after: "1.6.0"))
    #expect(update.downloadURL == update.domesticDownloadURL)
    #expect(throws: AppReleaseError.self) { try AppRelease.decodeGitee(payload(prerelease: true)).update(after: "1.6.0") }
    for url in [
        "https://gitee.com/rouxu/daymark-releases/releases/download/v1.7.0/Daymark-1.7.0-7.ipa",
        "https://gitee.com/bright-work/other/releases/download/v1.7.0/Daymark-1.7.0-7.ipa",
        "https://gitee.com/bright-work/daymark-releases/releases/download/v1.6.0/Daymark-1.7.0-7.ipa",
        "https://github.com/bright-m05/Daymark/releases/download/v1.7.0/Daymark-1.7.0-7.ipa",
        "https://gitee.com.evil.example/bright-work/daymark-releases/releases/download/v1.7.0/Daymark-1.7.0-7.ipa"
    ] {
        #expect(throws: AppReleaseError.self) { try AppRelease.decodeGitee(payload(url: url)).update(after: "1.6.0") }
    }
    #expect(throws: (any Error).self) { try AppRelease.decodeGitee(Data("{\"tag_name\":\"v1.7.0\",\"assets\":[]}".utf8)) }
    #expect(AppUpdate.acceptsDownloadResponse(statusCode: 200, mimeType: "application/zip", finalURL: URL(string: "https://foruda.gitee.com/download/file.ipa?token=abc")))
}

@Test func routeRaceSkipsFailuresAndSelectsFirstSuccess() async {
    let failed = URL(string: "https://github.com/failure")!
    let fast = URL(string: "https://gitee.com/success")!
    let slow = URL(string: "https://daymark-updates.white-bright.workers.dev/slow")!
    let result = await AppUpdate.firstReachable([failed, slow, fast]) { url in
        if url == failed { return false }
        if url == slow {
            do { try await Task.sleep(for: .seconds(1)) } catch { return false }
        }
        return true
    }
    #expect(result == fast)
    #expect(await AppUpdate.firstReachable([failed, fast, slow], probe: { _ in false }) == nil)
    #expect(await AppUpdate.firstReachable([], probe: { _ in true }) == nil)
}

@Test func releaseNotesAreOptionalAndBoundedForConfirmation() throws {
    #expect(try release().update(after: "1.6.0")?.notes == "")
    let payload: [String: Any] = ["tag_name": "v1.7.0", "draft": false, "prerelease": false,
        "body": String(repeating: "更", count: 700),
        "assets": [["name": "Daymark-1.7.0-7.ipa", "browser_download_url": "https://github.com/bright-m05/Daymark/releases/download/v1.7.0/Daymark-1.7.0-7.ipa"]]]
    let parsed = try JSONDecoder().decode(AppRelease.self, from: JSONSerialization.data(withJSONObject: payload))
    #expect(try parsed.update(after: "1.6.0")?.notes.count == 600)
}


@Test func staleOrUnavailableUpdateSourcesDoNotHideTheNewestRelease() async throws {
    let github = AppRelease.latestURL
    let gitee = AppRelease.domesticLatestURL
    let mirror = AppRelease.mirrorLatestURL
    let stale = try release(tag: "v1.6.18").update(after: "1.6.18")
    let update = try release().update(after: "1.6.18")
    let newest = try await AppUpdate.latest(from: [github, gitee, mirror]) { source in
        if source == github { return stale }
        if source == gitee { throw URLError(.timedOut) }
        return update
    }
    #expect(newest?.version == "1.7.0")
}
