import Foundation

/// Immutable snapshot of inspector state produced by `ObserveInspectorSnapshotUseCase`.
public struct InspectorSnapshot: Sendable, Equatable {
    public let logs: [NetworkLog]
    public let events: [TraceEvent]
    public let mockRules: [MockRule]
    public let dbTables: [DbTable]
    public let settings: AppTraceSettings

    public init(
        logs: [NetworkLog],
        events: [TraceEvent],
        mockRules: [MockRule],
        dbTables: [DbTable],
        settings: AppTraceSettings
    ) {
        self.logs = logs
        self.events = events
        self.mockRules = mockRules
        self.dbTables = dbTables
        self.settings = settings
    }
}

/// Groups all inspector domain use cases (mirroring Android's `InspectorUseCases`).
@MainActor
public struct InspectorUseCases {
    public let observeSnapshot: () -> InspectorSnapshot
    public let clearFeed: () -> Void
    public let saveMockRule: (MockRule) -> Void
    public let toggleMockRule: (String) -> Void
    public let removeMockRule: (String) -> Void
    public let clearDbTable: (String) -> Void
    public let updateSettings: ((inout AppTraceSettings) -> Void) -> Void

    public init(
        logRepository: NetworkLogRepository,
        eventRepository: TraceEventRepository,
        mockRuleRepository: MockRuleRepository,
        localDbRepository: LocalDbRepository,
        settingsRepository: SettingsRepository
    ) {
        self.observeSnapshot = {
            InspectorSnapshot(
                logs: logRepository.logs,
                events: eventRepository.events,
                mockRules: mockRuleRepository.rules,
                dbTables: localDbRepository.tables,
                settings: settingsRepository.settings
            )
        }
        self.clearFeed = {
            logRepository.clear()
            eventRepository.clear()
        }
        self.saveMockRule = { rule in mockRuleRepository.upsert(rule) }
        self.toggleMockRule = { id in mockRuleRepository.toggle(id: id) }
        self.removeMockRule = { id in mockRuleRepository.remove(id: id) }
        self.clearDbTable = { name in localDbRepository.clear(name: name) }
        self.updateSettings = { transform in settingsRepository.update(transform) }
    }
}
