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

@Test func explicitRecoveryPreservesCorruptionAndRestoresValidBackup() throws {
    let folder = try temporaryDirectory(); defer { try? FileManager.default.removeItem(at: folder) }
    let store = SnapshotStore(directory: folder)
    let damaged = Data("damaged".utf8); try damaged.write(to: store.fileURL)
    let restored = DaySnapshot(events: [day()])
    try store.replaceWithBackup(restored)
    #expect(try store.load() == restored)
    let preserved = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).filter { $0.lastPathComponent.hasPrefix("before-restore-") }
    #expect(preserved.count == 1)
    #expect(try Data(contentsOf: preserved[0]) == damaged)
}
@Test func lunarLeapMonthFallsBackToRegularMonth() throws {
    var e = day(CivilDate(year: 2023, month: 3, day: 22), kind: .countdown, annual: true)
    e.calendarStyle = .lunar // leap second month, first day
    #expect(try DayCounter.value(for: e, now: date("2024-03-10 12:00"), calendar: calendar()).state == .today)
}
@Test func renamingChapterPreservesFrozenValueAcrossTimezones() throws {
    let source = try DayChapter(name: "子日历_1", start: date("2026-01-01 00:00", "Asia/Tokyo"), end: date("2026-01-02 12:00", "Asia/Tokyo"), precise: false, calendar: calendar("Asia/Tokyo"))
    let renamed = try source.edited(name: "第一段", start: source.start, end: source.end)
    #expect(renamed.value == source.value)
    #expect(renamed.id == source.id)
}
@Test func webBackupImportsChaptersStyleAndProfile() throws {
    let json = ##"{"format":"daymark-web","version":1,"data":{"events":[{"id":"run","name":"跑步","kind":"record","date":"2026-11-30","time":"","pin":true,"calendar":"lunar","note":"继续","history":[{"id":"h1","start":"2026-11-01","end":"2026-11-11","time":"","endTime":""}],"appearance":{"style":"retro","bg":"#f1e7d3","fg":"#66503b","detail":true}}],"account":"admin","profileNames":{"admin":"Bright"},"lang":"en"}}"##
    let backup = try DayBackup.decode(Data(json.utf8))
    #expect(backup.snapshot.events[0].chapters[0].value.days == "10")
    #expect(backup.snapshot.events[0].pinned)
    #expect(backup.snapshot.events[0].calendarStyle == .lunar)
    #expect(backup.snapshot.events[0].appearance.theme == .retro)
    #expect(backup.snapshot.preferences.name == "Bright")
    #expect(backup.snapshot.preferences.language == .en)
    #expect(try DayBackup.decode(Data(json.utf8)).snapshot.events[0].id == backup.snapshot.events[0].id)
}
@Test func widgetOnlyExportIsNotMistakenForFullBackup() throws {
    #expect(throws: (any Error).self) { try DayBackup.decode(Data(#"{"format":"daymark-widget","version":1,"events":[]}"#.utf8)) }
}
@Test func widgetProfilesKeepIndependentDisplayState() throws {
    let folder = try temporaryDirectory(); defer { try? FileManager.default.removeItem(at: folder) }
    let states = WidgetDisplayStore(directory: folder)
    let a = UUID(), b = UUID()
    try states.setDetailed(true, for: a)
    #expect(states.detailed(for: a, fallback: false))
    #expect(!states.detailed(for: b, fallback: false))
}
@Test func desktopWidgetTimeFormatOverridesSavedProfileAndPreservesExistingChoices() {
    var exact = day()
    exact.time = ClockTime(hour: 8, minute: 30)
    let dateOnly = day()
    let profile = WidgetProfile(name: "桌面", dayID: exact.id, detailed: false)
    var snapshot = DaySnapshot(events: [dateOnly, exact], defaultDayID: dateOnly.id)
    snapshot.widgetProfiles = [profile]

    let identifier = profile.id.uuidString
    #expect(snapshot.widgetDay(profileID: identifier, dayID: dateOnly.id.uuidString, detailedOverride: true, legacyDetailed: false)?.id == exact.id)
    #expect(snapshot.widgetDay(profileID: identifier, dayID: nil, detailedOverride: true, legacyDetailed: false)?.detailed == true)
    #expect(snapshot.widgetDay(profileID: identifier, dayID: nil, detailedOverride: nil, legacyDetailed: true)?.detailed == false)
    snapshot.widgetProfiles[0].detailed = true
    #expect(snapshot.widgetDay(profileID: identifier, dayID: nil, detailedOverride: false, legacyDetailed: true)?.detailed == false)
    #expect(snapshot.widgetDay(profileID: identifier, dayID: nil, detailedOverride: nil, legacyDetailed: false)?.detailed == true)
    #expect(snapshot.widgetDay(profileID: nil, dayID: exact.id.uuidString, detailedOverride: nil, legacyDetailed: false)?.detailed == false)
    #expect(snapshot.widgetDay(profileID: nil, dayID: nil, detailedOverride: true, legacyDetailed: false)?.detailed == false)
    #expect(snapshot.widgetDay(profileID: UUID().uuidString, dayID: exact.id.uuidString, detailedOverride: true, legacyDetailed: true) == nil)
}
@Test func completedStorageMigrationKeepsSharedEditsOnRelaunch() throws {
    let local = DaySnapshot(events: [day()])
    var shared = local; shared.events[0].name = "最新修改"; shared.revision = UUID()
    let link = StorageLink(sharedPath: "/shared", localRevision: local.revision)
    #expect(link.prefersShared(path: "/shared", local: local, shared: shared))
    var offlineEdit = local; offlineEdit.revision = UUID()
    #expect(!link.prefersShared(path: "/shared", local: offlineEdit, shared: shared))
}
@Test func webCategoriesAndLegacyChapterNotesSurvive() throws {
    let raw = #"{"format":"daymark-web","version":1,"data":{"events":[{"id":"a","name":"A","date":"2026-01-01","appearance":{"category":"solid","style":"minimal"},"history":[{"id":"h","start":"2025-01-01","end":"2025-01-02","note":"旧备注"}]}]}}"#
    let backup = try DayBackup.decode(Data(raw.utf8))
    #expect(backup.snapshot.events[0].appearance.theme == .solid)
    #expect(backup.snapshot.events[0].chapters[0].legacyNote == "旧备注")
}
@Test func mergeRemapsWidgetProfilesToTheirImportedDay() throws {
    let original = day()
    var other = original; other.name = "另一个日子"
    var local = DaySnapshot(events: [original])
    let profile = WidgetProfile(name: "桌面", dayID: original.id)
    local.widgetProfiles = [profile]
    var incoming = DaySnapshot(events: [other]); incoming.widgetProfiles = [profile]
    let result = try local.merging(incoming)
    #expect(result.widgetProfiles.count == 2)
    #expect(result.widgetProfiles[1].id != profile.id)
    #expect(result.widgetProfiles[1].dayID == result.events[1].id)
    #expect(result.widgetProfiles[1].dayID != original.id)
}

@Test func chapterNumberingIgnoresCustomNamesAndHandlesIntegerLimit() throws {
    var e = try day().archiving(at: date("2026-12-10 12:00"), calendar: calendar())
    e.chapters[0].name = "1234"
    #expect(try e.archiving(at: date("2026-12-12 12:00"), calendar: calendar()).chapters.last?.name == "子日历_2")
    e.chapters[0].name = "子日历_\(Int.max)"
    #expect(try e.archiving(at: date("2026-12-12 12:00"), calendar: calendar()).chapters.last?.name == "子日历_2")
    e.chapters[0].name = "子日历_12"
    #expect(try e.archiving(at: date("2026-12-12 12:00"), calendar: calendar()).chapters.last?.name == "子日历_13")
}

@Test func chapterNumberingRejectsMalformedPrefixesAndAvoidsFallbackCollisions() throws {
    var e = try day().archiving(at: date("2026-12-10 12:00"), calendar: calendar())
    for name in ["1234", "训练子日历_1234", "子日历_子日历_1234", "子日历_+1234", "子日历_-1", "子日历_0", "子日历_１２３４", "子日历_999999999999999999999999"] {
        e.chapters[0].name = name
        #expect(try e.archiving(at: date("2026-12-12 12:00"), calendar: calendar()).chapters.last?.name == "子日历_2")
    }
    e.chapters[0].name = "子日历_\(Int.max)"
    var other = e.chapters[0]; other.id = UUID(); other.name = "子日历_3"
    e.chapters.append(other)
    let result = try e.archiving(at: date("2026-12-12 12:00"), calendar: calendar())
    #expect(result.chapters.last?.name == "子日历_2")
    #expect(Set(result.chapters.map(\.name)).count == result.chapters.count)
}
