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
    static let description = IntentDescription("选择已保存的小组件或直接选择日子。显示方式可在主屏幕单独设置，也可跟随 App。")
    @Parameter(title: "已保存的小组件") var profile: WidgetProfileEntity?
    @Parameter(title: "日子（未选已保存的小组件时使用）") var day: DayEntity?
    // Keep the previous parameter for widgets installed before the display picker.
    @Parameter(title: "显示天、时、分", default: true) var detailed: Bool
    @Parameter(title: "显示方式", default: .followApp) var displayMode: WidgetTimeDisplayMode

    static var parameterSummary: some ParameterSummary {
        Summary {
            \.$profile
            \.$day
            \.$displayMode
        }
    }
}

enum WidgetTimeDisplayMode: String, AppEnum {
    case followApp, days, precise

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "显示方式"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .followApp: "跟随 App 设置",
        .days: "仅显示天数",
        .precise: "显示天、时、分"
    ]

    var detailedOverride: Bool? {
        switch self {
        case .followApp: nil
        case .days: false
        case .precise: true
        }
    }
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
