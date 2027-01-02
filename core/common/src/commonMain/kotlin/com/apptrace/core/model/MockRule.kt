package com.apptrace.core.model

import com.apptrace.core.format.AppTraceConstants
import kotlinx.serialization.Serializable

/** API mock rule matched against outgoing HTTP requests. */
@Serializable
data class MockRule(
    val id: String,
    val method: String = AppTraceConstants.HTTP_METHOD_GET,
    val pathPattern: String,
    val statusCode: Int = AppTraceConstants.DEFAULT_MOCK_STATUS_CODE,
    val delayMs: Long = 0L,
    val responseBody: String = "{}",
    val responseHeaders: Map<String, String> = mapOf(
        AppTraceConstants.HEADER_CONTENT_TYPE to AppTraceConstants.MIME_JSON,
    ),
    val enabled: Boolean = true,
    val multipartFieldPattern: String? = null,
    val multipartFilenamePattern: String? = null,
    val multipartContentTypePattern: String? = null,
    val responseBodyBase64: Boolean = false,
) {
    val hasMultipartCriteria: Boolean
        get() = !multipartFieldPattern.isNullOrBlank() ||
            !multipartFilenamePattern.isNullOrBlank() ||
            !multipartContentTypePattern.isNullOrBlank()

    val multipartSpecificity: Int
        get() = listOf(
            multipartFieldPattern,
            multipartFilenamePattern,
            multipartContentTypePattern,
        ).count { !it.isNullOrBlank() }

    fun matches(requestMethod: String, requestUrl: String): Boolean =
        matches(
            requestMethod = requestMethod,
            requestUrl = requestUrl,
            multipartParts = emptyList(),
        )

    fun matches(
        requestMethod: String,
        requestUrl: String,
        multipartParts: List<MultipartPartMetadata>,
    ): Boolean {
        if (!enabled) return false
        val methodMatches = method.equals(AppTraceConstants.HTTP_METHOD_ANY, ignoreCase = true) ||
            method.equals(requestMethod, ignoreCase = true)
        if (!methodMatches || !requestUrl.lowercase().contains(pathPattern.lowercase())) return false
        if (!hasMultipartCriteria) return true
        if (multipartParts.isEmpty()) return false
        val fieldNeed = multipartFieldPattern?.trim()?.takeIf { it.isNotEmpty() }
        val filenameNeed = multipartFilenamePattern?.trim()?.takeIf { it.isNotEmpty() }
        val mimeNeed = multipartContentTypePattern?.trim()?.takeIf { it.isNotEmpty() }
        return multipartParts.any { part ->
            val fieldOk = fieldNeed == null || (part.fieldName?.lowercase()?.contains(fieldNeed.lowercase()) == true)
            val filenameOk = filenameNeed == null || (part.filename?.lowercase()?.contains(filenameNeed.lowercase()) == true)
            val mimeOk = mimeNeed == null || (part.contentType?.lowercase()?.contains(mimeNeed.lowercase()) == true)
            fieldOk && filenameOk && mimeOk
        }
    }

    fun hasSameMultipartCriteriaAs(other: MockRule): Boolean =
        normalizePattern(multipartFieldPattern) == normalizePattern(other.multipartFieldPattern) &&
            normalizePattern(multipartFilenamePattern) == normalizePattern(other.multipartFilenamePattern) &&
            normalizePattern(multipartContentTypePattern) == normalizePattern(other.multipartContentTypePattern)

    private fun normalizePattern(value: String?): String =
        value?.trim()?.lowercase().orEmpty()
}
