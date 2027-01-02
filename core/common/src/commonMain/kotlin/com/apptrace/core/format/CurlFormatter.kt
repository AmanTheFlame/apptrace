package com.apptrace.core.format

import com.apptrace.core.common.extensions.escapeSingleQuotes

/** Generates reproducible cURL commands with optional header redaction. */
object CurlFormatter {
    fun format(
        method: String,
        url: String,
        headers: Map<String, String> = emptyMap(),
        body: String? = null,
    ): String {
        val parts = mutableListOf("curl -X ${method.uppercase()}")
        headers.forEach { (key, value) ->
            parts.add("-H '$key: ${value.escapeSingleQuotes()}'")
        }
        if (!body.isNullOrBlank()) {
            parts.add("--data-raw '${body.escapeSingleQuotes()}'")
        }
        parts.add("'$url'")
        return parts.joinToString(separator = " ")
    }
}
