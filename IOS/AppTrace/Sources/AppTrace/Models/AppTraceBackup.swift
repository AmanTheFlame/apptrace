import Foundation


/// Versioned plain UTF-8 JSON snapshot exported outside the app sandbox (Files / iCloud Drive)
/// so App Trace data can be restored after reinstalling or clearing app data.
/// Mirrors Android's `AppTraceBackupSnapshot`.
public struct AppTraceBackupSnapshot: Codable, Sendable, Equatable {
    public var version: Int
    public var packageName: String
    public var createdAtMillis: Int64
    public var networkLogs: [NetworkLog]
    public var traceEvents: [TraceEvent]
    public var dbTables: [DbTable]
    public var mockRules: [MockRule]
    public var seenItemIds: Set<String>
    public var settings: AppTraceSettings?

    public init(
        version: Int = AppTraceConstants.externalBackupVersion,
        packageName: String = Bundle.main.bundleIdentifier ?? "app",
        createdAtMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        networkLogs: [NetworkLog] = [],
        traceEvents: [TraceEvent] = [],
        dbTables: [DbTable] = [],
        mockRules: [MockRule] = [],
        seenItemIds: Set<String> = [],
        settings: AppTraceSettings? = nil
    ) {
        self.version = version
        self.packageName = packageName
        self.createdAtMillis = createdAtMillis
        self.networkLogs = networkLogs
        self.traceEvents = traceEvents
        self.dbTables = dbTables
        self.mockRules = mockRules
        self.seenItemIds = seenItemIds
        self.settings = settings
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? AppTraceConstants.externalBackupVersion
        packageName = try c.decodeIfPresent(String.self, forKey: .packageName) ?? ""
        createdAtMillis = try c.decodeIfPresent(Int64.self, forKey: .createdAtMillis) ?? 0
        networkLogs = try c.decodeIfPresent([NetworkLog].self, forKey: .networkLogs) ?? []
        traceEvents = try c.decodeIfPresent([TraceEvent].self, forKey: .traceEvents) ?? []
        dbTables = try c.decodeIfPresent([DbTable].self, forKey: .dbTables) ?? []
        mockRules = try c.decodeIfPresent([MockRule].self, forKey: .mockRules) ?? []
        seenItemIds = try c.decodeIfPresent(Set<String>.self, forKey: .seenItemIds) ?? []
        settings = try c.decodeIfPresent(AppTraceSettings.self, forKey: .settings)
    }
}

/// Encodes and decodes `AppTraceBackupSnapshot` JSON payloads with optional header redaction.
public enum AppTraceBackupCodec {
    public static func backupFileName(packageName: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "._-"))
        let cleaned = packageName.trimmingCharacters(in: .whitespacesAndNewlines)
            .unicodeScalars
            .map { allowed.contains($0) ? Character($0) : "_" }
        let joined = String(cleaned).trimmingCharacters(in: CharacterSet(charactersIn: "_"))
        let safe = joined.isEmpty ? "app" : joined
        return "\(AppTraceConstants.externalBackupFilePrefix)\(safe)\(AppTraceConstants.externalBackupFileSuffix)"
    }

    public static func encode(
        _ snapshot: AppTraceBackupSnapshot,
        redactSensitiveHeaders: Bool,
        extraRedactedHeaders: Set<String> = []
    ) throws -> String {
        var outgoing = snapshot
        if redactSensitiveHeaders {
            let keysToRedact = Set(
                (AppTraceConstants.defaultRedactedHeaders.union(extraRedactedHeaders))
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                    .filter { !$0.isEmpty }
            )
            outgoing.networkLogs = snapshot.networkLogs.map { log in
                log.redacted(enabled: true, keysToRedact: keysToRedact)
            }
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(outgoing)
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    public static func decode(_ rawJson: String) -> AppTraceBackupSnapshot? {
        let trimmed = rawJson.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else { return nil }
        guard let parsed = try? JSONDecoder().decode(AppTraceBackupSnapshot.self, from: data) else {
            return nil
        }
        guard (1...AppTraceConstants.externalBackupVersion).contains(parsed.version) else {
            return nil
        }
        return parsed
    }

    public static func totalItemCount(_ snapshot: AppTraceBackupSnapshot) -> Int {
        snapshot.networkLogs.count
            + snapshot.traceEvents.count
            + snapshot.dbTables.count
            + snapshot.mockRules.count
    }
}
