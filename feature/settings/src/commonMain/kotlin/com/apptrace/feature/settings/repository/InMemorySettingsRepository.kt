package com.apptrace.feature.settings.repository

import com.apptrace.core.model.AppTraceSettings
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

/** Thread-safe in-memory implementation of [SettingsRepository]. */
class InMemorySettingsRepository(
    initial: AppTraceSettings = AppTraceSettings(),
) : SettingsRepository {
    private val _settings = MutableStateFlow(value = initial)
    override val settings: StateFlow<AppTraceSettings> = _settings.asStateFlow()

    override fun update(transform: (AppTraceSettings) -> AppTraceSettings) {
        _settings.update(function = transform)
    }
}
