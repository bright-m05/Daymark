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
    static let description = IntentDescription("选择已保存的小组件，使用它的日子和显示方式；也可直接选择日子。日子留空时，展示 App 小组件页设置的默认日子。")
    @Parameter(title: "已保存的小组件") var profile: WidgetProfileEntity?
    @Parameter(title: "日子（未选已保存的小组件时使用）") var day: DayEntity?
    @Parameter(title: "显示天、时、分（未选已保存的小组件时使用）", default: true) var detailed: Bool
}

struct WidgetProfileEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "已保存的小组件"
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
