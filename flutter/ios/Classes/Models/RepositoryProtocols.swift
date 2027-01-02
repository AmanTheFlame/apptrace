import Foundation

/// Domain repository contracts following SOLID Dependency Inversion.
/// Concrete implementations live in `AppTraceData`.
@MainActor
public protocol NetworkLogRepository: AnyObject {
    var logs: [NetworkLog] { get }
    var maxLogs: Int { get set }
    func add(_ log: NetworkLog)
    func removeByIds(_ ids: Set<String>)
    func prune(olderThanMillis cutoff: Int64)
    func replaceAll(_ nextLogs: [NetworkLog])
    func clear()
}

@MainActor
public protocol TraceEventRepository: AnyObject {
    var events: [TraceEvent] { get }
    func add(_ event: TraceEvent)
    func removeByIds(_ ids: Set<String>)
    func prune(olderThanMillis cutoff: Int64)
    func replaceAll(_ nextEvents: [TraceEvent])
    func clear()
}

@MainActor
public protocol MockRuleRepository: AnyObject {
    var rules: [MockRule] { get }
    func upsert(_ rule: MockRule)
    func toggle(id: String)
    func remove(id: String)
    func replaceAll(_ nextRules: [MockRule])
    func findMatch(method: String, url: String) -> MockRule?
    func findMatch(method: String, url: String, multipartParts: [MultipartPartMetadata]) -> MockRule?
}

public extension MockRuleRepository {
    func findMatch(method: String, url: String, multipartParts: [MultipartPartMetadata]) -> MockRule? {
        rules
            .filter { $0.matches(requestMethod: method, requestUrl: url, multipartParts: multipartParts) }
            .sorted { $0.multipartSpecificity > $1.multipartSpecificity }
            .first
    }
}

@MainActor
public protocol LocalDbRepository: AnyObject {
    var tables: [DbTable] { get }
    func upsert(_ table: DbTable)
    func replaceAll(_ nextTables: [DbTable])
    func clear(name: String)
}

@MainActor
public protocol SettingsRepository: AnyObject {
    var settings: AppTraceSettings { get set }
    func update(_ transform: (inout AppTraceSettings) -> Void)
}
