package com.apptrace.feature.inspector.usecase

import com.apptrace.core.export.HarFormatter
import com.apptrace.core.model.TraceEvent
import com.apptrace.core.model.NetworkLog

/** Abstraction for generating a human-readable bug report summary. */
interface ExportQaSummaryUseCase {
    operator fun invoke(logs: List<NetworkLog>, events: List<TraceEvent>): String
}

class ExportQaSummaryUseCaseImpl : ExportQaSummaryUseCase {
    override fun invoke(logs: List<NetworkLog>, events: List<TraceEvent>): String =
        HarFormatter.toQaSummary(logs, events)
}
