import Foundation

public enum ProvisioningGroups {
    /// Extract metadata from the app's own signed mobileprovision. This is not a
    /// signature verifier: the OS container entitlement check is authoritative.
    public static func read(_ data: Data) -> [String] {
        guard data.count < 4 * 1024 * 1024,
              let begin = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: begin.lowerBound..<data.endIndex),
              let plist = try? PropertyListSerialization.propertyList(from: data[begin.lowerBound..<end.upperBound], format: nil) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any],
              let groups = entitlements["com.apple.security.application-groups"] as? [String] else { return [] }
        return groups
    }
    public static func resolve(base: String, declared: [String], hinted: [String], accessible: (String) -> Bool) throws -> String {
        let candidates = Set(declared + hinted + [base]).filter {
            ($0 == base || $0.hasPrefix(base + ".")) && accessible($0)
        }.sorted()
        guard !candidates.isEmpty else { throw DaymarkError.unavailableGroup }
        guard candidates.count == 1 else { throw DaymarkError.ambiguousGroup }
        return candidates[0]
    }
}
