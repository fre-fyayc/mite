import Foundation

struct FavoritePair: Codable, Equatable {
    var label: String
    var projectId: Int
    var serviceId: Int
}

struct AppConfig: Codable, Equatable {
    var account: String
    var pairs: [FavoritePair]
    var roundUpMinutes: Int?
    /// Set when the menu switch turns rounding off. `roundUpMinutes` is kept so turning it on again restores it.
    var roundUpOff = false
    /// Ask on the first log-on of a weekday when working time has not started.
    var startReminder = true
    /// The reminder counts from the screen unlock instead of opening the lid or waking the Mac.
    var reminderFromUnlock = false
    /// Leave 30 minutes out of working time for lunch once the day passes 6 hours.
    var lunchBreak = false
    /// Control-Option-M opens the menu from any app.
    var globalShortcut = true
    /// Daily target for the working-time clock. The menu bar turns red after this many minutes.
    var standardMinutes: Int?
    /// Pair that receives the unbooked difference. Both ids are set together.
    var differenceProjectId: Int?
    var differenceServiceId: Int?
    /// Pair whose entry holds the day's start, breaks, and end. Both ids are set together. Nil keeps the times out of mite.
    var timesProjectId: Int?
    var timesServiceId: Int?

    static let empty = AppConfig(account: "", pairs: [])

    init(
        account: String,
        pairs: [FavoritePair],
        roundUpMinutes: Int? = nil,
        roundUpOff: Bool = false,
        startReminder: Bool = true,
        reminderFromUnlock: Bool = false,
        lunchBreak: Bool = false,
        globalShortcut: Bool = true,
        standardMinutes: Int? = nil,
        differenceProjectId: Int? = nil,
        differenceServiceId: Int? = nil,
        timesProjectId: Int? = nil,
        timesServiceId: Int? = nil
    ) {
        self.account = account
        self.pairs = pairs
        self.roundUpMinutes = roundUpMinutes
        self.roundUpOff = roundUpOff
        self.startReminder = startReminder
        self.reminderFromUnlock = reminderFromUnlock
        self.lunchBreak = lunchBreak
        self.globalShortcut = globalShortcut
        self.standardMinutes = standardMinutes
        self.differenceProjectId = differenceProjectId
        self.differenceServiceId = differenceServiceId
        self.timesProjectId = timesProjectId
        self.timesServiceId = timesServiceId
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        account = try container.decodeIfPresent(String.self, forKey: .account) ?? ""
        pairs = try container.decodeIfPresent([FavoritePair].self, forKey: .pairs) ?? []
        roundUpMinutes = try container.decodeIfPresent(Int.self, forKey: .roundUpMinutes)
        roundUpOff = try container.decodeIfPresent(Bool.self, forKey: .roundUpOff) ?? false
        startReminder = try container.decodeIfPresent(Bool.self, forKey: .startReminder) ?? true
        reminderFromUnlock = try container.decodeIfPresent(Bool.self, forKey: .reminderFromUnlock) ?? false
        lunchBreak = try container.decodeIfPresent(Bool.self, forKey: .lunchBreak) ?? false
        globalShortcut = try container.decodeIfPresent(Bool.self, forKey: .globalShortcut) ?? true
        standardMinutes = nil
        differenceProjectId = nil
        differenceServiceId = nil
        if let minutes = try container.decodeIfPresent(Int.self, forKey: .standardMinutes), minutes > 0 {
            standardMinutes = minutes
        }
        let project = try container.decodeIfPresent(Int.self, forKey: .differenceProjectId)
        let service = try container.decodeIfPresent(Int.self, forKey: .differenceServiceId)
        if let project, let service {
            differenceProjectId = project
            differenceServiceId = service
        }
        if let project = try container.decodeIfPresent(Int.self, forKey: .timesProjectId),
           let service = try container.decodeIfPresent(Int.self, forKey: .timesServiceId) {
            timesProjectId = project
            timesServiceId = service
        }
    }

    /// Block size used when finishing a timer. Nil when rounding is off.
    var activeRoundUpMinutes: Int? {
        guard !roundUpOff, let roundUpMinutes, roundUpMinutes > 0 else { return nil }
        return roundUpMinutes
    }

    var differencePair: FavoritePair? {
        guard let differenceProjectId, let differenceServiceId else { return nil }
        return pairs.first { $0.projectId == differenceProjectId && $0.serviceId == differenceServiceId }
    }

    var timesPair: FavoritePair? {
        guard let timesProjectId, let timesServiceId else { return nil }
        return pairs.first { $0.projectId == timesProjectId && $0.serviceId == timesServiceId }
    }
}

enum MinuteRounding {
    /// Next full block for one entry. `already` is the minutes saved before this run. `since` is when this run started.
    static func ceil(already: Int, since: Date, increment: Int, now: Date = Date()) -> Int {
        guard increment > 0 else { return max(0, already) }
        let total = Double(max(0, already)) * 60 + max(0, now.timeIntervalSince(since))
        guard total > 0 else { return 0 }
        let slots = (total / Double(increment * 60)).rounded(.up)
        return Int(slots) * increment
    }

    /// Next full block for a minute total mite has already stored. An exact multiple stays as it is.
    static func ceil(minutes: Int, increment: Int) -> Int {
        guard increment > 0 else { return max(0, minutes) }
        guard minutes > 0 else { return 0 }
        let slots = (Double(minutes) / Double(increment)).rounded(.up)
        return Int(slots) * increment
    }
}

enum ConfigError: LocalizedError {
    case unreadable(String)

    var errorDescription: String? {
        switch self {
        case let .unreadable(detail):
            return detail
        }
    }

    static func describe(_ error: Error) -> String {
        let detail: String
        if let decoding = error as? DecodingError {
            switch decoding {
            case let .keyNotFound(key, context):
                detail = "Missing \(codingPath(context, extra: key.stringValue))."
            case let .typeMismatch(_, context):
                detail = "Wrong type of value at \(codingPath(context))."
            case let .valueNotFound(_, context):
                detail = "Missing value at \(codingPath(context))."
            case let .dataCorrupted(context):
                detail = context.debugDescription
            @unknown default:
                detail = decoding.localizedDescription
            }
        } else {
            detail = error.localizedDescription
        }
        let clipped = detail.count > 180 ? String(detail.prefix(180)) + "…" : detail
        return "Could not read \(FavoritesStore.displayPath). \(clipped)"
    }

    private static func codingPath(_ context: DecodingError.Context, extra: String? = nil) -> String {
        var parts = context.codingPath.map(\.stringValue)
        if let extra {
            parts.append(extra)
        }
        return parts.isEmpty ? "the file" : parts.joined(separator: ".")
    }
}

enum FavoritesStore {
    private static let decoder = JSONDecoder()
    private static let cacheLock = NSLock()
    /// Last decoded config and the file stamp it came from. The menu-bar clock reads the config every second.
    nonisolated(unsafe) private static var cache: (stamp: FileStamp, config: AppConfig)?

    private struct FileStamp: Equatable {
        let modified: Date
        let size: Int
    }

    private static func stamp() -> FileStamp? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
              let modified = attributes[.modificationDate] as? Date,
              let size = attributes[.size] as? Int
        else { return nil }
        return FileStamp(modified: modified, size: size)
    }

    /// Set only by the snapshot mode, so it renders sample data and never touches the real file.
    nonisolated(unsafe) static var directoryOverride: URL?

    static var fileURL: URL {
        if let directoryOverride {
            return directoryOverride.appendingPathComponent("config.json")
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/mite-menu/config.json")
    }

    static var displayPath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let path = fileURL.path
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }

    static func normalizeAccount(_ raw: String) -> String? {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        let withScheme = value.contains("://") ? value : "https://\(value)"
        if let host = URL(string: withScheme)?.host, !host.isEmpty {
            value = host
        }
        let suffix = ".mite.de"
        if value.lowercased().hasSuffix(suffix) {
            value = String(value.dropLast(suffix.count))
        }
        value = value.split(separator: ".").first.map(String.init) ?? value
        value = value.lowercased()
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-"))
        guard !value.isEmpty, value.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            return nil
        }
        return value
    }

    /// Reads the config file. The decoded value is reused until the file's modification date or size changes.
    static func load() throws -> AppConfig {
        guard let current = stamp() else { return .empty }
        cacheLock.lock()
        defer { cacheLock.unlock() }
        if let cache, cache.stamp == current {
            return cache.config
        }
        do {
            let data = try Data(contentsOf: fileURL)
            let config = data.isEmpty ? AppConfig.empty : try decoder.decode(AppConfig.self, from: data)
            cache = (current, config)
            return config
        } catch let error as ConfigError {
            throw error
        } catch {
            throw ConfigError.unreadable(ConfigError.describe(error))
        }
    }

    static func save(_ config: AppConfig) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var object: [String: Any] = [
            "account": config.account,
            "pairs": config.pairs.map { pair -> [String: Any] in
                [
                    "label": pair.label,
                    "projectId": pair.projectId,
                    "serviceId": pair.serviceId,
                ]
            },
        ]
        if let roundUpMinutes = config.roundUpMinutes, roundUpMinutes > 0 {
            object["roundUpMinutes"] = roundUpMinutes
            if config.roundUpOff {
                object["roundUpOff"] = true
            }
        }
        if !config.startReminder {
            object["startReminder"] = false
        }
        if config.reminderFromUnlock {
            object["reminderFromUnlock"] = true
        }
        if config.lunchBreak {
            object["lunchBreak"] = true
        }
        if !config.globalShortcut {
            object["globalShortcut"] = false
        }
        if let standardMinutes = config.standardMinutes, standardMinutes > 0 {
            object["standardMinutes"] = standardMinutes
        }
        if let projectId = config.differenceProjectId, let serviceId = config.differenceServiceId {
            object["differenceProjectId"] = projectId
            object["differenceServiceId"] = serviceId
        }
        if let projectId = config.timesProjectId, let serviceId = config.timesServiceId {
            object["timesProjectId"] = projectId
            object["timesServiceId"] = serviceId
        }
        var data = try JSONSerialization.data(
            withJSONObject: object,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        )
        if data.last != 0x0A {
            data.append(0x0A)
        }
        try data.write(to: fileURL, options: .atomic)
    }

    static func setAccount(_ account: String) throws {
        var config = try load()
        config.account = account
        try save(config)
    }

    static func addPair(_ pair: FavoritePair) throws {
        var config = try load()
        config.pairs.append(pair)
        try save(config)
    }

    static func ensureFile() throws {
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            try save(.empty)
        }
    }

    static func suggestedLabel(project: MiteProject, service: MiteService) -> String {
        let customer = project.customerName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let prefix = customer.isEmpty ? project.name : customer
        return "\(prefix) — \(service.name)"
    }
}
