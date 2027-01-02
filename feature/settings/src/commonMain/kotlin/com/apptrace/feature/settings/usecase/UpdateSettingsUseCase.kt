package com.apptrace.feature.settings.usecase

import com.apptrace.core.model.AppTraceSettings
import com.apptrace.feature.settings.repository.SettingsRepository

/** Abstraction for updating AppTrace UI and alert settings. */
interface UpdateSettingsUseCase {
    operator fun invoke(transform: (AppTraceSettings) -> AppTraceSettings)
}

class UpdateSettingsUseCaseImpl(
    private val settingsRepository: SettingsRepository,
) : UpdateSettingsUseCase {
    override fun invoke(transform: (AppTraceSettings) -> AppTraceSettings) {
        settingsRepository.update(transform)
    }
}
