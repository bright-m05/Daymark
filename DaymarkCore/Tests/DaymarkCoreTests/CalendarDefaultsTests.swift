import Foundation
import Testing
@testable import DaymarkCore

@Test func exactTimeDefaultsFollowTimeUntilExplicitlyChanged() throws {
    var event = day()
    #expect(!event.detailed)
    event.time = ClockTime(hour: 4, minute: 29)
    #expect(event.detailed)
    event.detailed = false
    event.time = nil
    event.time = ClockTime(hour: 5, minute: 30)
    #expect(!event.detailed)
    #expect(try JSONDecoder().decode(DayRecord.self, from: JSONEncoder().encode(event)) == event)
}

@Test func legacyExactTimeMissingDisplaySettingDefaultsToDetailed() throws {
    let original = day(time: ClockTime(hour: 4, minute: 29))
    var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(original)) as? [String: Any])
    json.removeValue(forKey: "detailed")
    let restored = try JSONDecoder().decode(DayRecord.self, from: JSONSerialization.data(withJSONObject: json))
    #expect(restored.detailed)
    json["detailed"] = false
    #expect(try !JSONDecoder().decode(DayRecord.self, from: JSONSerialization.data(withJSONObject: json)).detailed)
}

@Test func themeColorOverridesPreserveLegacyDefaultsAndRoundTrip() throws {
    let defaults: [CalendarTheme: String] = [.classic: "191919", .retro: "FFF1DF", .minimal: "45667B", .solid: "365E99", .custom: "365E99"]
    for (theme, color) in defaults {
        var appearance = DayAppearance()
        appearance.theme = theme
        #expect(appearance.resolvedForeground == color)
        appearance.foregroundOverride = "A03455"
        #expect(appearance.resolvedForeground == "A03455")
        #expect(try JSONDecoder().decode(DayAppearance.self, from: JSONEncoder().encode(appearance)) == appearance)
        appearance.foregroundOverride = nil
        #expect(appearance.resolvedForeground == color)
    }
    let legacy = Data(#"{"theme":"retro","background":"F7FAFF","foreground":"365E99"}"#.utf8)
    #expect(try JSONDecoder().decode(DayAppearance.self, from: legacy).resolvedForeground == "FFF1DF")
}

@Test func widgetConfigurationsDefaultToFullTimeButKeepExplicitChoice() throws {
    let profile = WidgetProfile(name: "Widget", dayID: UUID())
    #expect(profile.detailed)
    var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(profile)) as? [String: Any])
    json.removeValue(forKey: "detailed")
    #expect(try JSONDecoder().decode(WidgetProfile.self, from: JSONSerialization.data(withJSONObject: json)).detailed)
    json["detailed"] = false
    #expect(try !JSONDecoder().decode(WidgetProfile.self, from: JSONSerialization.data(withJSONObject: json)).detailed)
}

@Test func appearanceOverrideAndExplicitDisplaySurviveBackupAndMerge() throws {
    var original = day(time: ClockTime(hour: 4, minute: 29))
    original.detailed = false
    original.appearance.foregroundOverride = "A03455"
    let snapshot = DaySnapshot(events: [original])
    let restored = try DayBackup.decode(DayBackup(snapshot: snapshot, assets: [:]).encoded()).snapshot
    #expect(restored == snapshot)
    var conflicting = original
    conflicting.appearance.foregroundOverride = "123456"
    let merged = try restored.merging(DaySnapshot(events: [conflicting]))
    #expect(Set(merged.events.compactMap(\.appearance.foregroundOverride)) == ["A03455", "123456"])
    #expect(merged.events.allSatisfy { !$0.detailed })
    original.appearance.foregroundOverride = "invalid"
    #expect(throws: (any Error).self) { try DaySnapshot(events: [original]).validated() }
}

@Test func webImportDefaultsOnlyWhenDisplaySettingAbsent() throws {
    let base: [String: Any] = ["format": "daymark-web", "version": 1, "data": ["events": [
        ["id": "one", "name": "Default", "date": "2026-12-05", "time": "12:30"],
        ["id": "two", "name": "Chosen", "date": "2026-12-05", "time": "12:30", "appearance": ["detail": false]]
    ]]]
    let events = try DayBackup.decode(JSONSerialization.data(withJSONObject: base)).snapshot.events
    #expect(events[0].detailed)
    #expect(!events[1].detailed)
}
