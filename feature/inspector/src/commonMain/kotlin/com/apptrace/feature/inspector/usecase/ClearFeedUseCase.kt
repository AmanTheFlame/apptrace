package com.apptrace.feature.inspector.usecase

import com.apptrace.feature.event.repository.TraceEventRepository
import com.apptrace.feature.activity.repository.NetworkLogRepository

/** Abstraction for clearing all captured HTTP logs and trace events. */
interface ClearFeedUseCase {
    operator fun invoke()
}

class ClearFeedUseCaseImpl(
    private val logRepository: NetworkLogRepository,
    private val eventRepository: TraceEventRepository,
) : ClearFeedUseCase {
    override fun invoke() {
        logRepository.clear()
        eventRepository.clear()
    }
}
