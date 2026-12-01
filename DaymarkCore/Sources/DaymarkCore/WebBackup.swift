import Foundation

enum WebBackup {
    static func convert(_ root: [String: Any]) throws -> DayBackup {
        guard root["format"] as? String == "daymark-web", root["version"] as? Int == 1,
              let source = root["data"] as? [String: Any], let rows = source["events"] as? [[String: Any]] else { throw DaymarkError.invalidSnapshot }
        var assets: [String: Data] = [:]
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = .current
        func civil(_ value: Any?) throws -> CivilDate {
            guard let text = value as? String else { throw DaymarkError.invalidDate }
            let parts = text.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 3 else { throw DaymarkError.invalidDate }
            let d = CivilDate(year: parts[0], month: parts[1], day: parts[2]); _ = try d.resolved(in: calendar); return d
        }
        func clock(_ value: Any?) throws -> ClockTime? {
            guard let text = value as? String, !text.isEmpty else { return nil }
            let parts = text.split(separator: ":").compactMap { Int($0) }
            guard parts.count == 2, (0...23).contains(parts[0]), (0...59).contains(parts[1]) else { throw DaymarkError.invalidTime }
            return ClockTime(hour: parts[0], minute: parts[1])
        }
        func image(_ value: Any?) throws -> String? {
            guard let text = value as? String, !text.isEmpty else { return nil }
            guard text.hasPrefix("data:image/"), let marker = text.range(of: ";base64,"),
                  let bytes = Data(base64Encoded: String(text[marker.upperBound...])), bytes.count <= 5 * 1024 * 1024 else { throw DaymarkError.invalidSnapshot }
            let name = UUID().uuidString + ".jpg"; assets[name] = bytes; return name
        }
        var events: [DayRecord] = []
        for row in rows {
            guard let oldID = row["id"] as? String, let name = row["name"] as? String else { throw DaymarkError.invalidSnapshot }
            let kind = DayKind(rawValue: row["kind"] as? String ?? "record") ?? .record
            var event = DayRecord(id: identifier(oldID), name: name, kind: kind, date: try civil(row["date"]), time: try clock(row["time"]), annual: kind == .countdown && (row["annual"] as? Bool ?? false))
            event.pinned = row["pin"] as? Bool ?? false
            event.note = row["note"] as? String ?? ""
            event.calendarStyle = CalendarStyle(rawValue: row["calendar"] as? String ?? "solar") ?? .solar
            let appearance = row["appearance"] as? [String: Any] ?? [:]
            let category = appearance["category"] as? String
            let theme = category == "solid" || category == "custom" ? category! : (appearance["style"] as? String ?? "minimal")
            event.appearance.theme = CalendarTheme(rawValue: theme) ?? .minimal
            if let bg = appearance["bg"] as? String { event.appearance.background = bg.replacingOccurrences(of: "#", with: "").uppercased() }
            if let fg = appearance["fg"] as? String { event.appearance.foreground = fg.replacingOccurrences(of: "#", with: "").uppercased() }
            event.appearance.photo = try image(appearance["photo"])
            event.detailed = event.time != nil && (appearance["detail"] as? Bool ?? false)
            for (index, row) in (row["history"] as? [[String: Any]] ?? []).enumerated() {
                let time = try clock(row["time"])
                let start = try civil(row["start"]).resolved(in: calendar, time: time)
                let end = try civil(row["end"]).resolved(in: calendar, time: try clock(row["endTime"]))
                var chapter = try DayChapter(name: row["name"] as? String ?? "子日历_\(index + 1)", start: start, end: end, precise: time != nil, calendar: calendar)
                chapter.legacyNote = row["note"] as? String
                chapter.id = identifier(oldID + ":" + (row["id"] as? String ?? String(index)))
                event.chapters.append(chapter)
            }
            events.append(event)
        }
        var snapshot = DaySnapshot(events: events, defaultDayID: events.first?.id)
        snapshot.preferences.language = AppLanguage(rawValue: source["lang"] as? String ?? "system") ?? .system
        if let account = source["account"] as? String, !account.isEmpty {
            snapshot.preferences.name = (source["profileNames"] as? [String: String])?[account] ?? account
            snapshot.preferences.avatar = try image((source["profilePhotos"] as? [String: String])?[account])
        }
        return try DayBackup(snapshot: snapshot, assets: assets).validated()
    }
    /// Stable identifier conversion for historical web IDs (not a security hash).
    private static func identifier(_ text: String) -> UUID {
        if let id = UUID(uuidString: text) { return id }
        func hash(_ seed: UInt64) -> UInt64 { text.utf8.reduce(seed) { ($0 ^ UInt64($1)) &* 1099511628211 } }
        let raw = String(format: "%016llx%016llx", hash(14695981039346656037), hash(7809847782465536322))
        let chars = Array(raw)
        let groups = [0..<8, 8..<12, 12..<16, 16..<20, 20..<32].map { String(chars[$0]) }
        return UUID(uuidString: groups.joined(separator: "-"))!
    }
}
