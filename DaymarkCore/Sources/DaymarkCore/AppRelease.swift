import Foundation

public enum AppReleaseError: Error, Sendable {
    case invalidVersion, unstableRelease, missingAsset
}

/// Numeric stable versions only; omitted minor/patch components normalize to zero.
public struct AppVersion: Comparable, Sendable {
    private let components: [Int]
    public init(_ value: String) throws {
        let value = value.hasPrefix("v") ? String(value.dropFirst()) : value
        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...3).contains(parts.count) else { throw AppReleaseError.invalidVersion }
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
    public let downloadURL: URL
    public var sideStoreURL: URL {
        var url = URLComponents()
        url.scheme = "sidestore"
        url.host = "install"
        url.queryItems = [URLQueryItem(name: "url", value: downloadURL.absoluteString)]
        return url.url!
    }
}

public struct AppRelease: Decodable, Sendable {
    public static let latestURL = URL(string: "https://api.github.com/repos/bright-m05/Daymark/releases/latest")!
    public static let releasesURL = URL(string: "https://github.com/bright-m05/Daymark/releases")!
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
        case draft, prerelease, assets
    }
    public func update(after currentVersion: String) throws -> AppUpdate? {
        guard !draft, !prerelease else { throw AppReleaseError.unstableRelease }
        guard try AppVersion(tag) > AppVersion(currentVersion) else { return nil }
        for asset in assets.sorted(by: { $0.name < $1.name }) {
            guard asset.name.hasPrefix("Daymark-"), asset.name.hasSuffix(".ipa"),
                  asset.name.utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || [45, 46, 95].contains($0) }),
                  let url = URLComponents(string: asset.download), url.scheme == "https", url.host == "github.com",
                  url.user == nil, url.password == nil, url.port == nil, url.query == nil, url.fragment == nil,
                  url.percentEncodedPath == "/bright-m05/Daymark/releases/download/\(tag)/\(asset.name)",
                  let downloadURL = url.url else { continue }
            return AppUpdate(version: tag.hasPrefix("v") ? String(tag.dropFirst()) : tag, downloadURL: downloadURL)
        }
        throw AppReleaseError.missingAsset
    }
}
