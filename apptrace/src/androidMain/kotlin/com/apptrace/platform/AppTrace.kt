package com.apptrace.platform

import android.content.Context
import android.content.Intent
import com.apptrace.core.model.TraceEvent
import com.apptrace.core.model.TraceEventType
import com.apptrace.data.repository.InMemoryNetworkLogRepository
import com.apptrace.feature.activity.repository.NetworkLogRepository
import com.apptrace.feature.db.repository.InMemoryLocalDbRepository
import com.apptrace.feature.db.repository.LocalDbRepository
import com.apptrace.feature.event.repository.InMemoryTraceEventRepository
import com.apptrace.feature.event.repository.TraceEventRepository
import com.apptrace.feature.inspector.AppTraceInspectorActivity
import com.apptrace.feature.mock.repository.InMemoryMockRuleRepository
import com.apptrace.feature.mock.repository.MockRuleRepository
import com.apptrace.feature.settings.repository.InMemorySettingsRepository
import com.apptrace.feature.settings.repository.SettingsRepository

object AppTrace {
    val logRepository: NetworkLogRepository = InMemoryNetworkLogRepository()
    val eventRepository: TraceEventRepository = InMemoryTraceEventRepository()
    val mockRuleRepository: MockRuleRepository = InMemoryMockRuleRepository()
    val localDbRepository: LocalDbRepository = InMemoryLocalDbRepository()
    val settingsRepository: SettingsRepository = InMemorySettingsRepository()

    private var crashListener: ((Throwable, TraceEvent) -> Unit)? = null

    fun init(context: Context) {
        // Platform initialization
    }

    fun openInspector(context: Context) {
        val intent = Intent(context, AppTraceInspectorActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    fun logCrash(throwable: Throwable, subtitle: String = "", meta: String = "") {
        val event = TraceEvent(
            id = "crash_${System.currentTimeMillis()}",
            type = TraceEventType.CRASH,
            title = throwable::class.simpleName ?: "Exception",
            subtitle = subtitle.ifEmpty { throwable.message ?: "Fatal exception" },
            meta = meta,
            timestampMillis = System.currentTimeMillis(),
            stackTrace = throwable.stackTraceToString(),
        )
        eventRepository.add(event)
        crashListener?.invoke(throwable, event)
    }

    fun logAnr(title: String, blockedMs: Long, subtitle: String = "", stackTrace: String = "") {
        val event = TraceEvent(
            id = "anr_${System.currentTimeMillis()}",
            type = TraceEventType.ANR,
            title = title,
            subtitle = subtitle,
            meta = "Watchdog ($blockedMs ms)",
            timestampMillis = System.currentTimeMillis(),
            stackTrace = stackTrace,
        )
        eventRepository.add(event)
    }

    fun logEvent(title: String, subtitle: String = "", meta: String = "", details: String = "") {
        val event = TraceEvent(
            id = "evt_${System.currentTimeMillis()}",
            type = TraceEventType.EVENT,
            title = title,
            subtitle = subtitle,
            meta = meta,
            timestampMillis = System.currentTimeMillis(),
        )
        eventRepository.add(event)
    }

    fun refreshDbTables() {
        // Live DB scan trigger
    }

    fun trackRecomposition(name: String, tag: String = "") {
        logEvent(title = "RecompositionTracked", subtitle = "$name ($tag)", meta = "PerfWatch")
    }

    fun watchLeak(target: Any, reason: String = "") {
        logEvent(title = "LeakWatcher", subtitle = "Watching ${target::class.simpleName}: $reason", meta = "MemoryWatch")
    }

    fun recordScreen(name: String, event: String, durationMs: Long = 0L) {
        logEvent(title = "ScreenLifecycle", subtitle = "$name → $event ($durationMs ms)", meta = "Lifecycle")
    }

    fun setOnCrashListener(listener: ((Throwable, TraceEvent) -> Unit)?) {
        crashListener = listener
    }

    fun pruneExpiredLogs() {
        logRepository.clear()
    }

    fun refreshNotification() {
        // Notification bar refresh
    }
}
