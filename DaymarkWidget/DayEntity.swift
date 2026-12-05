import AppIntents
import WidgetKit
import Foundation
import DaymarkCore

struct DayEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "日子"
    static let defaultQuery = DayEntityQuery()
    let id: String
    let name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}
struct DayEntityQuery: EntityQuery {
    private func available() -> [DayEntity] {
        guard let snapshot = try? SharedAccess.resolve().store?.load() else { return [] }
        return snapshot.events.map { DayEntity(id: $0.id.uuidString, name: $0.name) }
    }
    func entities(for identifiers: [String]) async throws -> [DayEntity] { available().filter { identifiers.contains($0.id) } }
    func suggestedEntities() async throws -> [DayEntity] { available() }
}
struct SelectDayIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "选择日子"
    static let description = IntentDescription("选择配置后使用配置中的日子和显示方式。未选配置时使用下面的日子和时间开关；日子留空则使用 App 小组件页设置的默认日子。")
    @Parameter(title: "显示配置（支持点击切换）") var profile: WidgetProfileEntity?
    @Parameter(title: "日子（未选配置时使用）") var day: DayEntity?
    @Parameter(title: "显示天、时、分（未选配置时使用）", default: true) var detailed: Bool
}

struct WidgetProfileEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "显示配置"
    static let defaultQuery = WidgetProfileQuery()
    let id: String
    let name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}
struct WidgetProfileQuery: EntityQuery {
    private func available() -> [WidgetProfileEntity] {
        guard let snapshot = try? SharedAccess.resolve().store?.load() else { return [] }
        return snapshot.widgetProfiles.map { WidgetProfileEntity(id: $0.id.uuidString, name: $0.name) }
    }
    func entities(for identifiers: [String]) async throws -> [WidgetProfileEntity] { available().filter { identifiers.contains($0.id) } }
    func suggestedEntities() async throws -> [WidgetProfileEntity] { available() }
}
struct SetWidgetDisplayIntent: AppIntent {
    static let title: LocalizedStringResource = "切换时间显示"
    @Parameter(title: "配置") var profileID: String
    @Parameter(title: "详细时间") var detailed: Bool
    init() {}
    init(profileID: String, detailed: Bool) { self.profileID = profileID; self.detailed = detailed }
    func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: profileID), let directory = SharedAccess.resolve().directory,
              let snapshot = try SharedAccess.resolve().store?.load(), snapshot.widgetProfiles.contains(where: { $0.id == id }) else { return .result() }
        try WidgetDisplayStore(directory: directory).setDetailed(detailed, for: id)
        WidgetCenter.shared.reloadTimelines(ofKind: "DaymarkDay")
        return .result()
    }
}
