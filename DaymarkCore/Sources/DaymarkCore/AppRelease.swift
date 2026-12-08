import Foundation

public enum AppReleaseError: Error, Sendable {
    case invalidVersion, unstableRelease, missingAsset
}

/// Stable MAJOR.MINOR.PATCH versions only.
public struct AppVersion: Comparable, Sendable {
    private let components: [Int]
    public init(_ value: String) throws {
        let value = value.hasPrefix("v") ? String(value.dropFirst()) : value
        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3 else { throw AppReleaseError.invalidVersion }
        var numbers: [Int] = []
        for part in parts {
            guard !part.isEmpty, part.utf8.allSatisfy({ (48...57).contains($0) }),
                  part.count == 1 || part.first != "0", let number = Int(part) else {
                throw AppReleaseError.invalidVersion
            }
            numbers.append(number)
        }
        components = numbers + Array(repeating: 0, count: 3 - numbers.count)
    }
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.components.lexicographicallyPrecedes(rhs.components)
    }
}

public struct AppUpdate: Equatable, Sendable {
    public let version: String
    public let notes: String
    public let downloadURL: URL
    public let primaryDownloadURL: URL
    public let domesticDownloadURL: URL
    public let backupDownloadURL: URL
    /// A stale successful mirror cannot hide a newer stable release on another source.
    public static func latest(from urls: [URL], load: @escaping @Sendable (URL) async throws -> AppUpdate?) async throws -> AppUpdate? {
        let responses = await withTaskGroup(of: (Int, AppUpdate?)?.self) { group in
            for (index, url) in urls.enumerated() {
                group.addTask {
                    do { return (index, try await load(url)) }
                    catch { return nil }
                }
            }
            var collected: [(Int, AppUpdate?)] = []
            for await response in group {
                if let response { collected.append(response) }
            }
            return collected.sorted { $0.0 < $1.0 }
        }
        guard !responses.isEmpty else { throw URLError(.badServerResponse) }
        var newest: (update: AppUpdate, version: AppVersion)?
        for (_, update) in responses {
            guard let update, let version = try? AppVersion(update.version) else { continue }
            if newest.map({ version > $0.version }) ?? true { newest = (update, version) }
        }
        return newest?.update
    }

    /// Probe independent routes together; failures do not hide another route's success.
    public static func firstReachable(_ urls: [URL], probe: @escaping @Sendable (URL) async -> Bool) async -> URL? {
        await withTaskGroup(of: URL?.self) { group in
            for url in urls {
                group.addTask { await probe(url) ? url : nil }
            }
            for await result in group {
                if let result {
                    group.cancelAll()
                    return result
                }
            }
            return nil
        }
    }
    /// A successful HTML error/login page must never count as an IPA preflight.
    public static func acceptsDownloadResponse(statusCode: Int, mimeType: String?, finalURL: URL?) -> Bool {
        guard statusCode == 200,
              let mimeType, ["application/octet-stream", "application/zip", "application/x-zip-compressed", "application/x-itunes-ipa"].contains(mimeType.lowercased()),
              let finalURL, let url = URLComponents(url: finalURL, resolvingAgainstBaseURL: false),
              url.scheme == "https", url.user == nil, url.password == nil, url.port == nil,
              let host = url.host else { return false }
        return ["github.com", "release-assets.githubusercontent.com", "objects.githubusercontent.com", "gitee.com", "foruda.gitee.com", AppRelease.mirrorHost].contains(host)
    }
    public var sideStoreURL: URL { sideStoreURL(for: downloadURL) }
    public func sideStoreURL(for downloadURL: URL) -> URL {
        var url = URLComponents()
        url.scheme = "sidestore"
        url.host = "install"
        url.queryItems = [URLQueryItem(name: "url", value: downloadURL.absoluteString)]
        return url.url!
    }
}

public struct AppRelease: Decodable, Sendable {
    public static let latestURL = URL(string: "https://api.github.com/repos/bright-m05/Daymark/releases/latest")!
    public static let domesticReleasesURL = URL(string: "https://gitee.com/bright-work/daymark-releases/releases")!
    public static let domesticLatestURL = URL(string: "https://gitee.com/api/v5/repos/bright-work/daymark-releases/releases/latest")!
    public static let mirrorHost = "daymark-updates.white-bright.workers.dev"
    public static let mirrorLatestURL = URL(string: "https://daymark-updates.white-bright.workers.dev/latest.json")!
    public static let releasesURL = URL(string: "https://github.com/bright-m05/Daymark/releases")!
    private let body: String?
    private let tag: String
    private let draft: Bool
    private let prerelease: Bool
    private let assets: [Asset]
    private struct Asset: Decodable, Sendable {
        let name: String
        let download: String
        enum CodingKeys: String, CodingKey { case name; case download = "browser_download_url" }
    }
    enum CodingKeys: String, CodingKey {
        case tag = "tag_name"
        case draft, prerelease, assets, body
    }
    /// Gitee's release API omits `draft`; GitHub/Cloudflare decoding still requires it.
    public static func decodeGitee(_ data: Data) throws -> AppRelease {
        struct GiteeRelease: Decodable {
            let body: String?
            let tag_name: String
            let prerelease: Bool
            let draft: Bool?
            let assets: [Asset]
        }
        let value = try JSONDecoder().decode(GiteeRelease.self, from: data)
        return AppRelease(body: value.body, tag: value.tag_name, draft: value.draft ?? false,
                          prerelease: value.prerelease,
                          assets: value.assets.filter { URLComponents(string: $0.download)?.host == "gitee.com" })
    }
    public func update(after currentVersion: String) throws -> AppUpdate? {
        guard !draft, !prerelease else { throw AppReleaseError.unstableRelease }
        guard try AppVersion(tag) > AppVersion(currentVersion) else { return nil }
        for asset in assets.sorted(by: { $0.name < $1.name }) {
            guard asset.name.hasPrefix("Daymark-"), asset.name.hasSuffix(".ipa"),
                  asset.name.utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || [45, 46, 95].contains($0) }),
                  let url = URLComponents(string: asset.download), url.scheme == "https",
                  url.user == nil, url.password == nil, url.port == nil, url.query == nil, url.fragment == nil,
                  let downloadURL = url.url else { continue }
            let primaryPath = "/bright-m05/Daymark/releases/download/\(tag)/\(asset.name)"
            let domesticPath = "/bright-work/daymark-releases/releases/download/\(tag)/\(asset.name)"
            let backupPath = "/releases/\(tag)/\(asset.name)"
            guard (url.host == "github.com" && url.percentEncodedPath == primaryPath)
                || (url.host == "gitee.com" && url.percentEncodedPath == domesticPath)
                || (url.host == Self.mirrorHost && url.percentEncodedPath == backupPath) else { continue }
            return AppUpdate(version: tag.hasPrefix("v") ? String(tag.dropFirst()) : tag,
                             notes: String((body ?? "").prefix(600)),
                             downloadURL: downloadURL,
                             primaryDownloadURL: URL(string: "https://github.com" + primaryPath)!,
                             domesticDownloadURL: URL(string: "https://gitee.com" + domesticPath)!,
                             backupDownloadURL: URL(string: "https://" + Self.mirrorHost + backupPath)!)
        }
        throw AppReleaseError.missingAsset
    }
}
