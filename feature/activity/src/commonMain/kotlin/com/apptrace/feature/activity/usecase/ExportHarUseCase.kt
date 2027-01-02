package com.apptrace.feature.activity.usecase

import com.apptrace.core.export.HarFormatter
import com.apptrace.core.model.NetworkLog

/** Abstraction for exporting HTTP transactions in HAR 1.2 JSON format. */
interface ExportHarUseCase {
    operator fun invoke(logs: List<NetworkLog>): String
}

class ExportHarUseCaseImpl : ExportHarUseCase {
    override fun invoke(logs: List<NetworkLog>): String =
        HarFormatter.toHar(logs)
}
