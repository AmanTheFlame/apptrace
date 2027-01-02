package com.apptrace.feature.event.repository

import com.apptrace.core.model.TraceEvent
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

/**
 * Thread-safe in-memory implementation of [TraceEventRepository].
 */
class InMemoryTraceEventRepository(
    override var maxEvents: Int = 500,
) : TraceEventRepository {
    private val _events = MutableStateFlow<List<TraceEvent>>(value = emptyList())
    override val events: StateFlow<List<TraceEvent>> = _events.asStateFlow()

    private val _isLoaded = MutableStateFlow(value = true)
    override val isLoaded: StateFlow<Boolean> = _isLoaded.asStateFlow()

    var retentionCutoffProvider: (() -> Long)? = null

    override fun add(event: TraceEvent) {
        val cutoff = retentionCutoffProvider?.invoke()
        _events.update { current ->
            val combined = listOf(event) + current
            val retained = if (cutoff != null) {
                combined.filter { it.timestampMillis >= cutoff }
            } else {
                combined
            }
            retained.take(maxEvents.coerceAtLeast(1))
        }
    }

    override fun removeByIds(ids: Set<String>) {
        if (ids.isEmpty()) return
        _events.update { current ->
            current.filterNot { it.id in ids }
        }
    }

    override fun clear() {
        _events.value = emptyList()
    }

    fun pruneOlderThan(cutoffMillis: Long) {
        _events.update { current ->
            current.filter { it.timestampMillis >= cutoffMillis }
        }
    }
}
