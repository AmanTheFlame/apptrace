package com.apptrace.core.model

import kotlinx.serialization.Serializable

/** Supported UI languages inside AppTrace Inspector Hub. */
@Serializable
enum class AppTraceLanguage(val code: String) {
    ENGLISH(code = "en"),
    BANGLA(code = "bn"),
}
