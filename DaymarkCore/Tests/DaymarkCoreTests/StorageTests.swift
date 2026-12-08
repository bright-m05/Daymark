import Foundation
import Testing
@testable import DaymarkCore

func temporaryDirectory() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}
@Test func appWriteCanBeReadBySeparateWidgetStore() throws {
    let folder = try temporaryDirectory(); defer { try? FileManager.default.removeItem(at: folder) }
    let app = SnapshotStore(directory: folder), widget = SnapshotStore(directory: folder)
    #expect(try widget.load() == nil)
    let event = day()
    let snapshot = DaySnapshot(events: [event], defaultDayID: event.id)
    try app.save(snapshot)
    #expect(try widget.load() == snapshot)
    let receipt = WidgetReceipt(revision: snapshot.revision, dayID: event.id, readAt: Date())
    try widget.saveReceipt(receipt)
    #expect(try app.receipt()?.revision == snapshot.revision)
}
@Test func invalidDataAndDuplicateIDsAreRejected() throws {
    let e = day()
    #expect(throws: (any Error).self) { try DaySnapshot(events: [e,e]).validated() }
    var invalid = e; invalid.name = "  "
    #expect(throws: (any Error).self) { try DaySnapshot(events: [invalid]).validated() }
    invalid = e; invalid.date = CivilDate(year: 2026, month: 2, day: 29)
    #expect(throws: (any Error).self) { try DaySnapshot(events: [invalid]).validated() }
    invalid = e; invalid.time = ClockTime(hour: 24, minute: 0)
    #expect(throws: (any Error).self) { try DaySnapshot(events: [invalid]).validated() }
}
@Test func corruptDataIsPreservedAndCannotBeOverwritten() throws {
    let folder = try temporaryDirectory(); defer { try? FileManager.default.removeItem(at: folder) }
    let store = SnapshotStore(directory: folder)
    let raw = Data("not a valid backup".utf8)
    try raw.write(to: store.fileURL)
    #expect(throws: (any Error).self) { try store.load() }
    #expect(try Data(contentsOf: store.recoveryURL) == raw)
    #expect(throws: (any Error).self) { try store.save(DaySnapshot()) }
    #expect(try Data(contentsOf: store.fileURL) == raw)
}
@Test func newerSchemaIsNotOverwrittenAndPreviousVersionIsRetained() throws {
    let folder = try temporaryDirectory(); defer { try? FileManager.default.removeItem(at: folder) }
    let store = SnapshotStore(directory: folder), first = DaySnapshot(events: [day()])
    try store.save(first)
    let next = DaySnapshot()
    try store.save(next)
    #expect(try JSONDecoder().decode(DaySnapshot.self, from: Data(contentsOf: store.previousURL)) == first)
    var newer = next; newer.schemaVersion = 99
    let raw = try JSONEncoder().encode(newer)
    try raw.write(to: store.fileURL)
    #expect(throws: (any Error).self) { try store.load() }
    #expect(throws: (any Error).self) { try store.save(next) }
    #expect(try Data(contentsOf: store.fileURL) == raw)
}

@Test func previousLibraryCanBeExplicitlyRestoredWithoutLosingDamagedBytes() throws {
    let folder = try temporaryDirectory()
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = SnapshotStore(directory: folder)
    let previous = DaySnapshot(events: [day()])
    try store.save(previous)
    try store.save(DaySnapshot())
    let damaged = Data("damaged snapshot".utf8)
    try damaged.write(to: store.fileURL, options: .atomic)
    #expect(throws: (any Error).self) { try store.load() }
    let recovered = try #require(try store.loadPrevious())
    try store.replaceWithBackup(recovered)
    #expect(try store.load() == previous)
    let preserved = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        .filter { $0.lastPathComponent.hasPrefix("before-restore-") }
    #expect(preserved.count == 1)
    #expect(try preserved.first.map { try Data(contentsOf: $0) } == damaged)
}


@Test func missingCurrentLibraryLeavesPreviousRecoveryAvailable() throws {
    let folder = try temporaryDirectory()
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = SnapshotStore(directory: folder)
    let previous = DaySnapshot(events: [day()])
    try store.save(previous)
    try store.save(DaySnapshot())
    try FileManager.default.removeItem(at: store.fileURL)
    #expect(try store.load() == nil)
    let recovered = try #require(try store.loadPrevious())
    try store.replaceWithBackup(recovered)
    #expect(try store.load() == previous)
}
