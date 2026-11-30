import Foundation
import Observation
import WidgetKit
import DaymarkCore

@MainActor @Observable
final class DayStore {
    private(set) var snapshot = DaySnapshot()
    private(set) var access = SharedAccess.resolve()
    private(set) var receipt: WidgetReceipt?
    private(set) var storageIssue: String?
    var canSave: Bool { access.store != nil && storageIssue == nil }
    init() { reload() }
    func reload() {
        access = SharedAccess.resolve()
        guard let store = access.store else { storageIssue = access.issue; return }
        do {
            snapshot = try store.load() ?? DaySnapshot()
            receipt = try? store.receipt()
            storageIssue = nil
        } catch { storageIssue = error.localizedDescription }
    }
    func save(_ event: DayRecord) throws {
        var next = snapshot
        if let index = next.events.firstIndex(where: { $0.id == event.id }) { next.events[index] = event }
        else { next.events.append(event) }
        if next.defaultDayID == nil { next.defaultDayID = event.id }
        try commit(next)
    }
    func setDefault(_ id: UUID) throws {
        var next = snapshot; next.defaultDayID = id
        try commit(next)
    }
    private func commit(_ updated: DaySnapshot) throws {
        guard canSave, let store = access.store else { throw DaymarkError.unavailableGroup }
        var next = updated
        next.revision = UUID(); next.savedAt = Date()
        try store.save(next)
        snapshot = next
        WidgetCenter.shared.reloadTimelines(ofKind: "DaymarkDay")
    }
    func refreshWidgets() { WidgetCenter.shared.reloadTimelines(ofKind: "DaymarkDay"); reload() }
}
