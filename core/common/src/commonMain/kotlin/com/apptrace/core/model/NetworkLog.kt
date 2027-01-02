package com.apptrace.core.model

import com.apptrace.core.format.AppTraceConstants
import kotlinx.serialization.Serializable

/** Immutable snapshot of a captured HTTP transaction. */
@Serializable
data class NetworkLog(
    val id: String,
    val method: String,
    val url: String,
    val requestTimeMillis: Long,
    val responseTimeMillis: Long? = null,
    val durationMs: Long? = null,
    val statusCode: Int? = null,
    val statusMessage: String? = null,
    val requestHeaders: Map<String, String> = emptyMap(),
    val responseHeaders: Map<String, String> = emptyMap(),
    val requestBody: String? = null,
    val responseBody: String? = null,
    val requestSizeBytes: Long = 0L,
    val responseSizeBytes: Long = 0L,
    val protocol: String? = null,
    val tlsVersion: String? = null,
    val cipherSuite: String? = null,
    val contentType: String? = null,
    val error: String? = null,
    val isMocked: Boolean = false,
    val mockRuleId: String? = null,
    val isCached: Boolean = false,
    val cachedFromMillis: Long? = null,
) {
    val host: String
        get() {
            val noScheme = url.substringAfter("://")
            return noScheme.substringBefore("/").substringBefore("?").substringBefore("#")
        }

    val isHttps: Boolean
        get() = url.startsWith(AppTraceConstants.HTTPS_SCHEME_PREFIX, ignoreCase = true)

    val totalSizeBytes: Long
        get() = requestSizeBytes + responseSizeBytes

    val path: String
        get() {
            val noScheme = url.substringAfter("://")
            val p = noScheme.substringAfter("/", "")
            return if (p.isEmpty()) "/" else "/$p"
        }

    val isSuccess: Boolean get() = error == null && statusCode != null && statusCode in 200..299
    val isClientError: Boolean get() = statusCode != null && statusCode in 400..499
    val isServerOrNetworkError: Boolean get() = error != null || (statusCode != null && statusCode >= 500)

    fun toShareText(): String = buildString {
        appendLine("$method $url")
        appendLine("Status: ${statusCode ?: if (error != null) "ERROR" else "PENDING"} ${statusMessage.orEmpty()}".trim())
        if (durationMs != null) appendLine("Duration: $durationMs ms")
        if (isMocked) appendLine("Mocked: true")
        if (requestHeaders.isNotEmpty()) {
            appendLine("\n--- Request Headers ---")
            requestHeaders.forEach { (k, v) -> appendLine("$k: $v") }
        }
        if (!requestBody.isNullOrBlank()) {
            appendLine("\n--- Request Body ---")
            appendLine(requestBody)
        }
        if (responseHeaders.isNotEmpty()) {
            appendLine("\n--- Response Headers ---")
            responseHeaders.forEach { (k, v) -> appendLine("$k: $v") }
        }
        if (!responseBody.isNullOrBlank()) {
            appendLine("\n--- Response Body ---")
            appendLine(responseBody)
        }
        if (!error.isNullOrBlank()) {
            appendLine("\n--- Error ---")
            appendLine(error)
        }
    }.trim()
}
