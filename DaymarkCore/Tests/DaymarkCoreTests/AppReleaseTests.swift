import Foundation
import Testing
@testable import DaymarkCore

@Test func releaseVersionsCompareNumericallyAndRejectUnstableTags() throws {
    #expect(try AppVersion("1.10.0") > AppVersion("1.9.9"))
    #expect(try AppVersion("v1.6.0") == AppVersion("1.6"))
    for invalid in ["", "1..2", "1.2.3-beta.1", "1.2.3+4", "1.2.3.4", "-1.2.3", "1.02.3", "1.two.3"] {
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
