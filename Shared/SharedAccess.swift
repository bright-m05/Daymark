import Foundation
import DaymarkCore

struct SharedAccess: Sendable {
    let groupID: String?
    let directory: URL?
    let issue: String?
    var store: SnapshotStore? { directory.map(SnapshotStore.init(directory:)) }

    static func resolve(bundle: Bundle = .main) -> SharedAccess {
        let base = bundle.object(forInfoDictionaryKey: "DaymarkAppGroup") as? String ?? "group.app.daymark.shared"
        let profile = bundle.url(forResource: "embedded", withExtension: "mobileprovision")
            .flatMap { try? Data(contentsOf: $0) }
        let declared = profile.map(ProvisioningGroups.read) ?? []
        // SideStore/AltStore may write the re-signed identifiers to this key.
        let hinted = bundle.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []
        let manager = FileManager.default
        do {
            let id = try ProvisioningGroups.resolve(base: base, declared: declared, hinted: hinted) {
                manager.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
            }
            guard let root = manager.containerURL(forSecurityApplicationGroupIdentifier: id) else { throw DaymarkError.unavailableGroup }
            return SharedAccess(groupID: id, directory: root.appendingPathComponent("Daymark", isDirectory: true), issue: nil)
        } catch { return SharedAccess(groupID: nil, directory: nil, issue: error.localizedDescription) }
    }
}
