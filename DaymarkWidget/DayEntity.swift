import AppIntents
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
    static let description = IntentDescription("一个小组件显示一个日子。留空使用默认日子。")
    @Parameter(title: "日子") var day: DayEntity?
    @Parameter(title: "显示天、时、分", default: false) var detailed: Bool
}
