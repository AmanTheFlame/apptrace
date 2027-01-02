package com.apptrace.feature.inspector.usecase

import com.apptrace.core.model.DbTable
import com.apptrace.feature.db.repository.LocalDbRepository
import com.apptrace.core.model.TraceEvent
import com.apptrace.feature.event.repository.TraceEventRepository
import com.apptrace.core.model.NetworkLog
import com.apptrace.feature.activity.repository.NetworkLogRepository
import com.apptrace.core.model.MockRule
import com.apptrace.feature.mock.repository.MockRuleRepository
import com.apptrace.core.model.AppTraceSettings
import com.apptrace.feature.settings.repository.SettingsRepository
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.combine

/** Combined immutable snapshot of all inspector data streams. */
data class InspectorSnapshot(
    val logs: List<NetworkLog>,
    val events: List<TraceEvent>,
    val rules: List<MockRule>,
    val tables: List<DbTable>,
    val settings: AppTraceSettings,
    val isFeedLoading: Boolean = false,
    val isMocksLoading: Boolean = false,
    val isDbLoading: Boolean = false,
)

/** Abstraction for observing the live unified inspector snapshot. */
interface ObserveInspectorSnapshotUseCase {
    operator fun invoke(): Flow<InspectorSnapshot>
}

class ObserveInspectorSnapshotUseCaseImpl(
    private val logRepository: NetworkLogRepository,
    private val eventRepository: TraceEventRepository,
    private val mockRuleRepository: MockRuleRepository,
    private val localDbRepository: LocalDbRepository,
    private val settingsRepository: SettingsRepository,
) : ObserveInspectorSnapshotUseCase {
    override fun invoke(): Flow<InspectorSnapshot> {
        val loadingFlow = combine(
            logRepository.isLoaded,
            eventRepository.isLoaded,
            mockRuleRepository.isLoaded,
            localDbRepository.isLoaded,
        ) { logsLoaded, eventsLoaded, rulesLoaded, tablesLoaded ->
            Triple(
                !logsLoaded || !eventsLoaded,
                !rulesLoaded,
                !tablesLoaded,
            )
        }
        val dataFlow = combine(
            logRepository.logs,
            eventRepository.events,
            mockRuleRepository.rules,
            localDbRepository.tables,
            settingsRepository.settings,
        ) { logs, events, rules, tables, settings ->
            InspectorSnapshot(
                logs = logs,
                events = events,
                rules = rules,
                tables = tables,
                settings = settings,
            )
        }
        return combine(dataFlow, loadingFlow) { snap, (feedLoading, mocksLoading, dbLoading) ->
            snap.copy(
                isFeedLoading = feedLoading,
                isMocksLoading = mocksLoading,
                isDbLoading = dbLoading,
            )
        }
    }
}
