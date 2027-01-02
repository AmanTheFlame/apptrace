import Foundation

#if canImport(CryptoKit)
import CryptoKit
#endif

/// AES-GCM encrypted persistence helper using the `ATENC1` prefix (matching AppTrace Android).
public enum AppTraceCryptoStorage {
    private static let magic = Data("ATENC1".utf8)
    private static let keyDefaultsKey = "com.apptrace.ios.storage_key"

    #if canImport(CryptoKit)
    private static func loadOrCreateKey() -> SymmetricKey {
        let defaults = UserDefaults.standard
        if let saved = defaults.data(forKey: keyDefaultsKey), saved.count == 32 {
            return SymmetricKey(data: saved)
        }
        let key = SymmetricKey(size: .bits256)
        defaults.set(key.withUnsafeBytes { Data($0) }, forKey: keyDefaultsKey)
        return key
    }

    public static func encrypt(_ plaintext: Data) -> Data {
        guard let sealed = try? AES.GCM.seal(plaintext, using: loadOrCreateKey()),
              let combined = sealed.combined else { return plaintext }
        var output = Data(capacity: magic.count + combined.count)
        output.append(magic)
        output.append(combined)
        return output
    }

    public static func decrypt(_ data: Data) -> Data {
        guard data.starts(with: magic) else { return data }
        let payload = data.dropFirst(magic.count)
        guard let box = try? AES.GCM.SealedBox(combined: payload),
              let plaintext = try? AES.GCM.open(box, using: loadOrCreateKey()) else { return Data() }
        return plaintext
    }
    #else
    public static func encrypt(_ plaintext: Data) -> Data { plaintext }
    public static func decrypt(_ data: Data) -> Data { data }
    #endif

    public static func storageDirectory() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("apptrace", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    public static func save<T: Encodable>(_ value: T, to fileName: String) {
        guard let encoded = try? JSONEncoder().encode(value) else { return }
        try? encrypt(encoded).write(to: storageDirectory().appendingPathComponent(fileName), options: .atomic)
    }

    public static func load<T: Decodable>(_ type: T.Type, from fileName: String) -> T? {
        guard let data = try? Data(contentsOf: storageDirectory().appendingPathComponent(fileName)), !data.isEmpty else { return nil }
        let decrypted = decrypt(data)
        return decrypted.isEmpty ? nil : (try? JSONDecoder().decode(type, from: decrypted))
    }

    public static func remove(_ fileName: String) {
        try? FileManager.default.removeItem(at: storageDirectory().appendingPathComponent(fileName))
    }
}

// MARK: - Concrete Repository Implementations (Data Layer)

@MainActor
public final class InMemoryNetworkLogRepository: NetworkLogRepository {
    public private(set) var logs: [NetworkLog] = []
    public var maxLogs: Int = AppTraceConstants.defaultMaxLogs
    private var persistenceFile: String?
    private var bodyDirectory: URL?

    nonisolated public init() {}

    public func attachPersistence(fileName: String = "network_logs.json", bodyDir: URL? = nil) {
        persistenceFile = fileName
        bodyDirectory = bodyDir ?? NetworkBodyStore.defaultDirectory()
        if let saved = AppTraceCryptoStorage.load([NetworkLog].self, from: fileName),
           let dir = bodyDirectory {
            logs = saved.map { NetworkBodyStore.hydrate($0, from: dir) }
            NetworkBodyStore.cleanOrphanBodies(in: dir, validLogIds: Set(logs.map(\.id)))
        }
    }

    public func add(_ log: NetworkLog) {
        logs.insert(log, at: 0)
        if let dir = bodyDirectory {
            NetworkBodyStore.writeBodies(to: dir, for: log)
        }
        if logs.count > maxLogs {
            let evicted = logs.suffix(from: maxLogs).map(\.id)
            logs = Array(logs.prefix(maxLogs))
            if let dir = bodyDirectory {
                NetworkBodyStore.deleteBodies(in: dir, ids: evicted)
            }
        }
        persist()
    }

    public func removeByIds(_ ids: Set<String>) {
        logs.removeAll { ids.contains($0.id) }
        if let dir = bodyDirectory {
            NetworkBodyStore.deleteBodies(in: dir, ids: ids)
        }
        persist()
    }

    public func prune(olderThanMillis cutoff: Int64) {
        let evicted = logs.filter { $0.requestTimeMillis < cutoff }.map(\.id)
        logs.removeAll { $0.requestTimeMillis < cutoff }
        if let dir = bodyDirectory, !evicted.isEmpty {
            NetworkBodyStore.deleteBodies(in: dir, ids: evicted)
        }
        persist()
    }

    public func replaceAll(_ nextLogs: [NetworkLog]) {
        let trimmed = Array(nextLogs.prefix(maxLogs))
        if let dir = bodyDirectory {
            NetworkBodyStore.clearAll(in: dir)
            for log in trimmed { NetworkBodyStore.writeBodies(to: dir, for: log) }
        }
        logs = trimmed
        persist()
    }

    public func clear() {
        logs.removeAll()
        if let dir = bodyDirectory { NetworkBodyStore.clearAll(in: dir) }
        if let persistenceFile { AppTraceCryptoStorage.remove(persistenceFile) }
    }

    private func persist() {
        if let persistenceFile {
            let metadataOnly = bodyDirectory == nil ? logs : logs.map(NetworkBodyStore.stripBodies)
            AppTraceCryptoStorage.save(metadataOnly, to: persistenceFile)
        }
    }
}

@MainActor
public final class InMemoryTraceEventRepository: TraceEventRepository {
    public private(set) var events: [TraceEvent] = []
    private let maxEvents: Int
    private var persistenceFile: String?

    nonisolated public init(maxEvents: Int = AppTraceConstants.defaultMaxLogs) {
        self.maxEvents = maxEvents
    }

    public func attachPersistence(fileName: String = "trace_events.json") {
        persistenceFile = fileName
        if let saved = AppTraceCryptoStorage.load([TraceEvent].self, from: fileName) {
            events = saved
        }
    }

    public func add(_ event: TraceEvent) {
        events.insert(event, at: 0)
        if events.count > maxEvents { events = Array(events.prefix(maxEvents)) }
        persist()
    }

    public func removeByIds(_ ids: Set<String>) {
        events.removeAll { ids.contains($0.id) }
        persist()
    }

    public func prune(olderThanMillis cutoff: Int64) {
        events.removeAll { $0.timestampMillis < cutoff }
        persist()
    }

    public func replaceAll(_ nextEvents: [TraceEvent]) {
        events = Array(nextEvents.prefix(maxEvents))
        persist()
    }

    public func clear() {
        events.removeAll()
        if let persistenceFile { AppTraceCryptoStorage.remove(persistenceFile) }
    }

    private func persist() {
        if let persistenceFile { AppTraceCryptoStorage.save(events, to: persistenceFile) }
    }
}

@MainActor
public final class InMemoryMockRuleRepository: MockRuleRepository {
    public private(set) var rules: [MockRule] = []
    private var persistenceFile: String?

    nonisolated public init() {}

    public func attachPersistence(fileName: String = "mock_rules.json") {
        persistenceFile = fileName
        if let saved = AppTraceCryptoStorage.load([MockRule].self, from: fileName) {
            rules = saved
        }
    }

    public func upsert(_ rule: MockRule) {
        if let idx = rules.firstIndex(where: { $0.id == rule.id }) {
            rules[idx] = rule
        } else {
            rules.insert(rule, at: 0)
        }
        persist()
    }

    public func toggle(id: String) {
        guard let idx = rules.firstIndex(where: { $0.id == id }) else { return }
        rules[idx].enabled.toggle()
        persist()
    }

    public func remove(id: String) {
        rules.removeAll { $0.id == id }
        persist()
    }

    public func replaceAll(_ nextRules: [MockRule]) {
        rules = nextRules
        persist()
    }

    public func findMatch(method: String, url: String) -> MockRule? {
        findMatch(method: method, url: url, multipartParts: [])
    }

    public func findMatch(method: String, url: String, multipartParts: [MultipartPartMetadata]) -> MockRule? {
        rules
            .filter { $0.matches(requestMethod: method, requestUrl: url, multipartParts: multipartParts) }
            .sorted { $0.multipartSpecificity > $1.multipartSpecificity }
            .first
    }

    private func persist() {
        if let persistenceFile { AppTraceCryptoStorage.save(rules, to: persistenceFile) }
    }
}

@MainActor
public final class InMemoryLocalDbRepository: LocalDbRepository {
    public private(set) var tables: [DbTable] = []
    private var persistenceFile: String?

    nonisolated public init() {}

    public func attachPersistence(fileName: String = "db_tables.json") {
        persistenceFile = fileName
        if let saved = AppTraceCryptoStorage.load([DbTable].self, from: fileName) {
            tables = saved
        }
    }

    public func upsert(_ table: DbTable) {
        if let idx = tables.firstIndex(where: { $0.id == table.id }) {
            tables[idx] = table
        } else {
            tables.append(table)
        }
        persist()
    }

    public func replaceAll(_ nextTables: [DbTable]) {
        tables = nextTables
        persist()
    }

    public func clear(name: String) {
        tables.removeAll { $0.name == name }
        persist()
    }

    private func persist() {
        if let persistenceFile { AppTraceCryptoStorage.save(tables, to: persistenceFile) }
    }
}

@MainActor
public final class UserDefaultsSettingsRepository: SettingsRepository {
    private static let key = "com.apptrace.ios.settings"
    public var settings: AppTraceSettings {
        didSet { save() }
    }

    nonisolated public init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let decoded = try? JSONDecoder().decode(AppTraceSettings.self, from: data) {
            self.settings = decoded
        } else {
            self.settings = AppTraceSettings()
        }
    }

    public func update(_ transform: (inout AppTraceSettings) -> Void) {
        var next = settings
        transform(&next)
        settings = next
    }

    private func save() {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
