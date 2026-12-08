import Testing
import Foundation
@testable import DaymarkCore

@Test func remoteDeletionConflictsWithOfflineEdit() throws {
    let id = UUID()
    let original = DayRecord(id: id, name: "Original", kind: .record, date: CivilDate(year: 2026, month: 12, day: 8))
    var edit = original
    edit.note = "Offline"
    let key = id.uuidString.lowercased()
    var state = CloudMergeState()
    state.known[key] = CloudChange(key: key, version: 1, value: .record(original))
    let deletion = CloudChange(key: key, version: 2, value: .deleted)
    let applied = state.observe(deletion, local: .record(edit))
    #expect(!applied)
    #expect(state.conflicts[key] == deletion)
    #expect(state.pending(local: [key: .record(edit)]).isEmpty)
    let reapplied = state.observe(deletion, local: .deleted)
    #expect(!reapplied)
    #expect(state.conflicts[key] == nil)
}

@Test func mergesIndependentRecordsAndKeepsDevicePreferences() throws {
    let remote = DayRecord(name: "Remote", kind: .record, date: CivilDate(year: 2026, month: 12, day: 8))
    let local = DayRecord(name: "Local", kind: .record, date: CivilDate(year: 2026, month: 12, day: 9))
    var snapshot = DaySnapshot(events: [local])
    snapshot.preferences.language = .zh
    let change = CloudChange(key: remote.id.uuidString.lowercased(), version: 2, value: .record(remote))
    var state = CloudMergeState()
    let applied = state.observe(change, local: nil)
    #expect(applied)
    try snapshot.applyCloud([change, CloudChange(key: "profile", version: 3, value: .profile(.init(name: "Synced", avatar: nil)))])
    #expect(Set(snapshot.events.map(\.id)) == [local.id, remote.id])
    #expect(snapshot.preferences.language == .zh)
    #expect(snapshot.preferences.name == "Synced")
    #expect(state.pending(local: snapshot.cloudValues).contains(local.id.uuidString.lowercased()))
}

@Test func stalePullDoesNotUndoAnAcknowledgedWrite() {
    let key = UUID().uuidString.lowercased()
    var state = CloudMergeState()
    state.known[key] = CloudChange(key: key, version: 8, value: .deleted)
    let older = CloudChange(key: key, version: 7, value: .deleted)
    let applied = state.observe(older, local: nil)
    #expect(!applied)
    #expect(state.known[key]?.version == 8)
}

@Test func newLocalRecordsDoNotConflictWithRemoteReordering() throws {
    let a = DayRecord(name: "A", kind: .record, date: CivilDate(year: 2026, month: 12, day: 8))
    let b = DayRecord(name: "B", kind: .record, date: CivilDate(year: 2026, month: 12, day: 8))
    let c = DayRecord(name: "C", kind: .record, date: CivilDate(year: 2026, month: 12, day: 8))
    var snapshot = DaySnapshot(events: [a, b, c], defaultDayID: a.id)
    var state = CloudMergeState()
    let base = CloudValue.order(.init(ids: [a.id, b.id], defaultDayID: a.id))
    state.known["order"] = CloudChange(key: "order", version: 1, value: base)
    let incoming = CloudChange(key: "order", version: 2, value: .order(.init(ids: [b.id, a.id], defaultDayID: a.id)))
    let localOrder = snapshot.orderForCloudMerge(known: state.known)
    let applied = state.observe(incoming, local: localOrder)
    #expect(applied)
    try snapshot.applyCloud([incoming])
    #expect(snapshot.events.map(\.id) == [b.id, a.id, c.id])
}


@Test func rejectedWriteDoesNotBlockOtherRecordsAndCanRetryAfterEdit() throws {
    let next = DayRecord(name: "Next", kind: .record, date: CivilDate(year: 2026, month: 12, day: 8))
    let nextKey = next.id.uuidString.lowercased()
    let longProfile = CloudValue.profile(.init(name: "Blocked", avatar: nil))
    let editedProfile = CloudValue.profile(.init(name: "Edited", avatar: nil))
    var state = CloudMergeState()
    state.reject(key: "profile", value: longProfile)
    let bytes = try JSONEncoder().encode(state)
    var restored = try JSONDecoder().decode(CloudMergeState.self, from: bytes)
    #expect(restored.pending(local: ["profile": longProfile, nextKey: .record(next)]) == [nextKey])
    restored.discardObsoleteRejections(local: ["profile": editedProfile, nextKey: .record(next)])
    #expect(restored.rejectedCount == 0)
    #expect(Set(restored.pending(local: ["profile": editedProfile, nextKey: .record(next)])) == ["profile", nextKey])
}
