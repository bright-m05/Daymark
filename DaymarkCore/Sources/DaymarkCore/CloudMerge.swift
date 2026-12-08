import Foundation

public struct CloudProfile: Codable, Equatable, Sendable {
    public let name: String
    public let avatar: String?
    public init(name: String, avatar: String?) { self.name = name; self.avatar = avatar }
}

public struct CloudOrder: Codable, Equatable, Sendable {
    public let ids: [UUID]
    public let defaultDayID: UUID?
    public init(ids: [UUID], defaultDayID: UUID?) { self.ids = ids; self.defaultDayID = defaultDayID }
}

public enum CloudValue: Codable, Equatable, Sendable {
    case record(DayRecord), profile(CloudProfile), order(CloudOrder), deleted

    public var image: String? {
        switch self {
        case .record(let record): record.appearance.photo
        case .profile(let profile): profile.avatar
        case .order, .deleted: nil
        }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() { self = .deleted }
        else if let record = try? container.decode(DayRecord.self) { self = .record(record) }
        else if let order = try? container.decode(CloudOrder.self) { self = .order(order) }
        else { self = .profile(try container.decode(CloudProfile.self)) }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .record(let record): try container.encode(record)
        case .profile(let profile): try container.encode(profile)
        case .order(let order): try container.encode(order)
        case .deleted: try container.encodeNil()
        }
    }
}

public struct CloudChange: Codable, Equatable, Sendable {
    public let key: String
    public let version: Int
    public let value: CloudValue
    public init(key: String, version: Int, value: CloudValue) {
        self.key = key; self.version = version; self.value = value
    }
}

public struct CloudMergeState: Codable, Sendable {
    public var cursor = 0
    public var known: [String: CloudChange] = [:]
    public var conflicts: [String: CloudChange] = [:]
    private var rejected: [String: CloudValue]?
    public init() {}

    /// Return true when the remote value should be written into the local library.
    public mutating func observe(_ incoming: CloudChange, local: CloudValue?) -> Bool {
        let key = incoming.key
        let prior = known[key]
        if incoming.version <= (prior?.version ?? 0) {
            if conflicts[key] == incoming && (local ?? .deleted) == incoming.value { conflicts.removeValue(forKey: key) }
            return false
        }
        known[key] = incoming
        let local = local ?? .deleted
        if incoming.value == local {
            conflicts.removeValue(forKey: key)
            return false
        }
        if conflicts[key] != nil || (local != .deleted && prior == nil) ||
            (prior != nil && local != prior?.value) {
            conflicts[key] = incoming
            return false
        }
        return true
    }

    /// Keep a permanently rejected value out of automatic retry while other records still sync.
    public mutating func reject(key: String, value: CloudValue) {
        var values = rejected ?? [:]
        values[key] = value
        rejected = values
    }

    public mutating func discardObsoleteRejections(local: [String: CloudValue]) {
        rejected = rejected?.filter { key, value in
            (local[key] ?? .deleted) == value && (known[key]?.value ?? .deleted) != value
        }
    }

    public var hasCloudHistory: Bool { cursor > 0 || !known.isEmpty }

    public var rejectedCount: Int { rejected?.count ?? 0 }

    public func pending(local: [String: CloudValue]) -> [String] {
        Set(local.keys).union(known.keys).filter {
            let value = local[$0] ?? .deleted
            return conflicts[$0] == nil && rejected?[$0] != value && value != (known[$0]?.value ?? .deleted)
        }.sorted { a, b in
            // Order is meaningful only after the referenced records exist in the cloud.
            if (a == "order") != (b == "order") { return b == "order" }
            return a < b
        }
    }
}

extension DaySnapshot {
    public var cloudValues: [String: CloudValue] {
        var values = Dictionary(uniqueKeysWithValues: events.map { ($0.id.uuidString.lowercased(), CloudValue.record($0)) })
        if preferences.name != DayPreferences().name || preferences.avatar != nil {
            values["profile"] = .profile(CloudProfile(name: preferences.name, avatar: preferences.avatar))
        }
        if !events.isEmpty {
            values["order"] = .order(CloudOrder(ids: events.map(\.id), defaultDayID: defaultDayID))
        }
        return values
    }

    /// Additions and deletions change the order list even when the user never reordered it.
    public func orderForCloudMerge(known: [String: CloudChange]) -> CloudValue? {
        let actual = cloudValue(for: "order", known: known["order"])
        let ids = Set(events.map(\.id))
        if case .order(let base)? = known["order"]?.value {
            let common = ids.intersection(base.ids)
            let oldRelativeOrder = base.ids.filter { common.contains($0) }
            let localRelativeOrder = events.map(\.id).filter { common.contains($0) }
            let changedDefault = defaultDayID != base.defaultDayID &&
                (base.defaultDayID == nil || base.defaultDayID.map { ids.contains($0) } == true)
            if oldRelativeOrder == localRelativeOrder && !changedDefault {
                return known["order"]?.value
            }
        } else if events.allSatisfy({ known[$0.id.uuidString.lowercased()]?.value != nil }) {
            // A blank device may have already imported records on an earlier page.
            return nil
        }
        return actual
    }

    /// An existing cloud profile or order can be explicitly returned to its default value.
    public func cloudValue(for key: String, known: CloudChange?) -> CloudValue? {
        if key == "profile", known != nil { return .profile(.init(name: preferences.name, avatar: preferences.avatar)) }
        if key == "order", known != nil { return .order(.init(ids: events.map(\.id), defaultDayID: defaultDayID)) }
        return cloudValues[key]
    }

    public func cloudValues(known: [String: CloudChange]) -> [String: CloudValue] {
        var values = cloudValues
        for key in ["profile", "order"] where values[key] == nil {
            values[key] = cloudValue(for: key, known: known[key])
        }
        return values
    }

    public mutating func applyCloud(_ changes: [CloudChange]) throws {
        for change in changes where change.key != "order" {
            switch change.value {
            case .record(let record):
                guard record.id.uuidString.lowercased() == change.key else { throw DaymarkError.invalidSnapshot }
                if let index = events.firstIndex(where: { $0.id == record.id }) { events[index] = record }
                else { events.append(record) }
            case .deleted:
                guard let id = UUID(uuidString: change.key) else { throw DaymarkError.invalidSnapshot }
                events.removeAll { $0.id == id }
            case .profile(let profile):
                guard change.key == "profile" else { throw DaymarkError.invalidSnapshot }
                preferences.name = profile.name
                preferences.avatar = profile.avatar
            case .order:
                throw DaymarkError.invalidSnapshot
            }
        }
        if let order = changes.last(where: { $0.key == "order" }) {
            guard case .order(let value) = order.value, Set(value.ids).count == value.ids.count else { throw DaymarkError.invalidSnapshot }
            let positions = Dictionary(uniqueKeysWithValues: value.ids.enumerated().map { ($0.element, $0.offset) })
            events = events.enumerated().sorted { a, b in
                (positions[a.element.id] ?? Int.max, a.offset) < (positions[b.element.id] ?? Int.max, b.offset)
            }.map(\.element)
            defaultDayID = value.defaultDayID
        }
        let ids = Set(events.map(\.id))
        widgetProfiles.removeAll { !ids.contains($0.dayID) }
        if let current = defaultDayID, !ids.contains(current) { defaultDayID = events.first?.id }
        _ = try validated()
    }
}
