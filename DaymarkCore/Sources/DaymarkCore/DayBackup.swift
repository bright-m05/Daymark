import Foundation

/// Portable complete backup: images are embedded, never external file URLs.
public struct DayBackup: Codable, Sendable {
    public var format = "daymark-native"
    public var version = 1
    public var snapshot: DaySnapshot
    public var assets: [String: Data]
    public init(snapshot: DaySnapshot, assets: [String: Data]) { self.snapshot = snapshot; self.assets = assets }
    public func validated() throws -> DayBackup {
        guard format == "daymark-native", version == 1 else { throw DaymarkError.unsupportedSchema }
        _ = try snapshot.validated()
        guard assets.count <= 10000, assets.values.reduce(0, { $0 + $1.count }) <= 50 * 1024 * 1024,
              assets.allSatisfy({ DaySnapshot.safeAsset($0.key) && $0.value.count <= 5 * 1024 * 1024 }) else { throw DaymarkError.invalidSnapshot }
        let references = snapshot.events.compactMap(\.appearance.photo) + [snapshot.preferences.avatar].compactMap { $0 }
        guard references.allSatisfy({ assets[$0] != nil }) else { throw DaymarkError.invalidSnapshot }
        return self
    }
    public func encoded() throws -> Data {
        _ = try validated()
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }
    public static func decode(_ data: Data) throws -> DayBackup {
        guard data.count <= 75 * 1024 * 1024 else { throw DaymarkError.invalidSnapshot }
        if let root = try JSONSerialization.jsonObject(with: data) as? [String: Any], root["format"] as? String == "daymark-web" {
            return try WebBackup.convert(root)
        }
        return try JSONDecoder().decode(Self.self, from: data).validated()
    }
}
