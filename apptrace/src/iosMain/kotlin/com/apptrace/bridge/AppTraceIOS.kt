package com.apptrace.bridge

import com.apptrace.feature.db.repository.InMemoryLocalDbRepository
import com.apptrace.feature.db.repository.LocalDbRepository
import com.apptrace.feature.event.repository.InMemoryTraceEventRepository
import com.apptrace.feature.event.repository.TraceEventRepository
import com.apptrace.data.repository.InMemoryNetworkLogRepository
import com.apptrace.feature.activity.repository.NetworkLogRepository
import com.apptrace.feature.inspector.usecase.InspectorUseCases
import com.apptrace.feature.inspector.usecase.createInspectorUseCases
import com.apptrace.feature.mock.repository.InMemoryMockRuleRepository
import com.apptrace.feature.mock.repository.MockRuleRepository
import com.apptrace.feature.settings.repository.InMemorySettingsRepository
import com.apptrace.feature.settings.repository.SettingsRepository

object AppTraceIOS {
    val logRepository: NetworkLogRepository = InMemoryNetworkLogRepository()
    val eventRepository: TraceEventRepository = InMemoryTraceEventRepository()
    val mockRuleRepository: MockRuleRepository = InMemoryMockRuleRepository()
    val localDbRepository: LocalDbRepository = InMemoryLocalDbRepository()
    val settingsRepository: SettingsRepository = InMemorySettingsRepository()

    val useCases: InspectorUseCases = createInspectorUseCases(
        logRepository = logRepository,
        eventRepository = eventRepository,
        mockRuleRepository = mockRuleRepository,
        localDbRepository = localDbRepository,
        settingsRepository = settingsRepository,
    )
}
