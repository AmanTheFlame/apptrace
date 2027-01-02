package com.apptrace.feature.inspector.usecase

import com.apptrace.feature.db.repository.LocalDbRepository
import com.apptrace.feature.db.usecase.ClearDbTableUseCase
import com.apptrace.feature.db.usecase.ClearDbTableUseCaseImpl
import com.apptrace.feature.event.repository.TraceEventRepository
import com.apptrace.feature.activity.repository.NetworkLogRepository
import com.apptrace.feature.mock.repository.MockRuleRepository
import com.apptrace.feature.mock.usecase.RemoveMockRuleUseCase
import com.apptrace.feature.mock.usecase.RemoveMockRuleUseCaseImpl
import com.apptrace.feature.mock.usecase.SaveMockRuleUseCase
import com.apptrace.feature.mock.usecase.SaveMockRuleUseCaseImpl
import com.apptrace.feature.mock.usecase.ToggleMockRuleUseCase
import com.apptrace.feature.mock.usecase.ToggleMockRuleUseCaseImpl
import com.apptrace.feature.settings.repository.SettingsRepository
import com.apptrace.feature.settings.usecase.UpdateSettingsUseCase
import com.apptrace.feature.settings.usecase.UpdateSettingsUseCaseImpl

/**
 * Aggregates inspector-related domain operations behind interfaces so composition roots
 * can inject or replace behavior without wiring each use case independently.
 */
data class InspectorUseCases(
    val observeSnapshot: ObserveInspectorSnapshotUseCase,
    val clearFeed: ClearFeedUseCase,
    val saveMockRule: SaveMockRuleUseCase,
    val toggleMockRule: ToggleMockRuleUseCase,
    val removeMockRule: RemoveMockRuleUseCase,
    val clearDbTable: ClearDbTableUseCase,
    val updateSettings: UpdateSettingsUseCase,
)

fun createInspectorUseCases(
    logRepository: NetworkLogRepository,
    eventRepository: TraceEventRepository,
    mockRuleRepository: MockRuleRepository,
    localDbRepository: LocalDbRepository,
    settingsRepository: SettingsRepository,
): InspectorUseCases = InspectorUseCases(
    observeSnapshot = ObserveInspectorSnapshotUseCaseImpl(
        logRepository = logRepository,
        eventRepository = eventRepository,
        mockRuleRepository = mockRuleRepository,
        localDbRepository = localDbRepository,
        settingsRepository = settingsRepository,
    ),
    clearFeed = ClearFeedUseCaseImpl(
        logRepository = logRepository,
        eventRepository = eventRepository,
    ),
    saveMockRule = SaveMockRuleUseCaseImpl(mockRuleRepository = mockRuleRepository),
    toggleMockRule = ToggleMockRuleUseCaseImpl(mockRuleRepository = mockRuleRepository),
    removeMockRule = RemoveMockRuleUseCaseImpl(mockRuleRepository = mockRuleRepository),
    clearDbTable = ClearDbTableUseCaseImpl(localDbRepository = localDbRepository),
    updateSettings = UpdateSettingsUseCaseImpl(settingsRepository = settingsRepository),
)
