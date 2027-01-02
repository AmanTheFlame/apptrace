package com.apptrace.core.model

import kotlinx.serialization.Serializable

/** Immutable paged slice of rows loaded from a local database table or preference store. */
@Serializable
data class DbTablePage(
    val rows: List<Map<String, String?>>,
    val totalRowCount: Int,
    val hasMore: Boolean,
    val columns: List<String> = emptyList(),
)
