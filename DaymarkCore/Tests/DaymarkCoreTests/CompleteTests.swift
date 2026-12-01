import Foundation
import Testing
@testable import DaymarkCore

@Test func legacySnapshotMigratesWithoutLosingDays() throws {
    let raw = try JSONEncoder().encode(DaySnapshot(events: [day()]))
    var json = try #require(JSONSerialization.jsonObject(with: raw) as? [String: Any])
    json["schemaVersion"] = 1; json.removeValue(forKey: "preferences")
    let restored = try JSONDecoder().decode(DaySnapshot.self, from: JSONSerialization.data(withJSONObject: json)).validated()
    #expect(restored.schemaVersion == 2)
    #expect(restored.events.count == 1)
    #expect(restored.preferences.language == .system)
}
@Test func lunarAnnualUsesLunarNewYearAndHoldsToday() throws {
    var e = day(CivilDate(year: 2025, month: 1, day: 29), kind: .countdown, annual: true)
    e.calendarStyle = .lunar
    #expect(try DayCounter.value(for: e, now: date("2026-02-16 12:00"), calendar: calendar()).days == "1")
    #expect(try DayCounter.value(for: e, now: date("2026-02-17 23:59"), calendar: calendar()).state == .today)
    #expect(try DayCounter.value(for: e, now: date("2026-02-18 00:00"), calendar: calendar()).days == "353")
}
@Test func chaptersFreezeAndHaveSequentialNames() throws {
    let e = day()
    let first = try e.archiving(at: date("2026-12-10 12:00"), calendar: calendar())
    #expect(first.chapters.first?.name == "子日历_1")
    #expect(first.chapters.first?.value.days == "10")
    #expect(first.date == CivilDate(year: 2026, month: 12, day: 10))
    let second = try first.archiving(at: date("2026-12-12 12:00"), calendar: calendar())
    #expect(second.chapters.last?.name == "子日历_2")
    #expect(second.chapters.first?.value.days == "10")
    #expect(throws: (any Error).self) { try e.archiving(at: date("2026-11-29 12:00"), calendar: calendar()) }
}
@Test func orderingKeepsPinnedSeparateAndStable() throws {
    var a = day(); a.name = "A"
    var b = day(); b.name = "B"; b.pinned = true
    var c = day(); c.name = "C"
    let s = DaySnapshot(events: [a,b,c])
    #expect(s.orderedEvents.map(\.name) == ["B","A","C"])
}
@Test func backupRoundTripsProfileChaptersAndImages() throws {
    var e = try day().archiving(at: date("2026-12-10 12:00"), calendar: calendar())
    e.appearance.photo = "test.jpg"
    var s = DaySnapshot(events: [e]); s.preferences.name = "Bright"
    let backup = DayBackup(snapshot: s, assets: ["test.jpg": Data([1,2,3])])
    let decoded = try DayBackup.decode(backup.encoded())
    #expect(decoded.snapshot == s)
    #expect(decoded.assets["test.jpg"] == Data([1,2,3]))
    #expect(throws: (any Error).self) { try DayBackup(snapshot: s, assets: ["../bad": Data()]).encoded() }
}
@Test func backupMergeKeepsBothConflictingIDs() throws {
    var e = day(); e.name = "本机"
    var incoming = e; incoming.name = "备份"
    let a = DaySnapshot(events: [e], defaultDayID: e.id)
    let b = DaySnapshot(events: [incoming])
    let combined = try a.merging(b)
    #expect(combined.events.count == 2)
    #expect(Set(combined.events.map(\.id)).count == 2)
    #expect(combined.defaultDayID == e.id)
    #expect(try a.merging(a).events.count == 1)
}
@Test func invalidChaptersAndAssetReferencesAreRejected() throws {
    var e = try day().archiving(at: date("2026-12-10 12:00"), calendar: calendar())
    e.chapters[0].name = " "
    #expect(throws: (any Error).self) { try DaySnapshot(events: [e]).validated() }
    e.chapters.removeAll(); e.appearance.photo = "../outside.jpg"
    #expect(throws: (any Error).self) { try DaySnapshot(events: [e]).validated() }
}
