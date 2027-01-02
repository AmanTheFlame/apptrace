package com.apptrace.core.export

import com.apptrace.core.format.AppTraceConstants
import com.apptrace.core.format.AppTraceFormat
import com.apptrace.core.model.NetworkLog
import com.apptrace.core.model.TraceEvent
import com.apptrace.core.model.TraceEventType
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.buildJsonArray
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import kotlinx.serialization.json.putJsonObject

import com.apptrace.core.common.version.AppTraceVersion

/**
 * Exports captured network traffic and events as HAR 1.2 JSON, session bundles,
 * or human-readable bug summaries.
 */
object HarFormatter {
    private val json = Json { prettyPrint = true }

    fun toHar(
        logs: List<NetworkLog>,
        redactHeaders: Boolean = true,
    ): String {
        val root = buildJsonObject {
            putJsonObject("log") {
                put("version", "1.2")
                putJsonObject("creator") {
                    put("name", "App Trace KMP")
                    put("version", AppTraceVersion.NAME)
                }
                put("entries", buildJsonArray {
                    logs.forEach { log ->
                        val reqHeaders = if (redactHeaders) sanitizeHeaders(log.requestHeaders) else log.requestHeaders
                        val resHeaders = if (redactHeaders) sanitizeHeaders(log.responseHeaders) else log.responseHeaders
                        val reqBody = log.requestBody
                        val resBody = log.responseBody

                        add(buildJsonObject {
                            put(
                                "startedDateTime",
                                AppTraceFormat.timeWithMillis(log.requestTimeMillis)
                            )
                            put("time", log.durationMs ?: 0L)
                            val httpVersion = when (log.protocol?.lowercase()) {
                                "h2", "http/2" -> "HTTP/2.0"
                                "http/1.0" -> "HTTP/1.0"
                                else -> "HTTP/1.1"
                            }
                            putJsonObject("request") {
                                put("method", log.method)
                                put("url", log.url)
                                put("httpVersion", httpVersion)
                                put("queryString", buildJsonArray {
                                    parseQueryParams(log.url).forEach { (k, v) ->
                                        add(buildJsonObject {
                                            put("name", k)
                                            put("value", v)
                                        })
                                    }
                                })
                                put("headers", buildJsonArray {
                                    reqHeaders.forEach { (k, v) ->
                                        add(buildJsonObject {
                                            put("name", k)
                                            put("value", v)
                                        })
                                    }
                                })
                                put("bodySize", log.requestSizeBytes)
                                if (reqBody != null) {
                                    putJsonObject("postData") {
                                        put(
                                            "mimeType",
                                            reqHeaders[AppTraceConstants.HEADER_CONTENT_TYPE]
                                                ?: AppTraceConstants.MIME_JSON
                                        )
                                        put("text", reqBody)
                                    }
                                }
                            }
                            putJsonObject("response") {
                                put("status", log.statusCode ?: 0)
                                put("statusText", log.statusMessage ?: log.error.orEmpty())
                                put("httpVersion", httpVersion)
                                put("headers", buildJsonArray {
                                    resHeaders.forEach { (k, v) ->
                                        add(buildJsonObject {
                                            put("name", k)
                                            put("value", v)
                                        })
                                    }
                                })
                                put("bodySize", log.responseSizeBytes)
                                putJsonObject("content") {
                                    put("size", log.responseSizeBytes)
                                    put(
                                        "mimeType",
                                        log.contentType ?: resHeaders[AppTraceConstants.HEADER_CONTENT_TYPE]
                                        ?: "text/plain"
                                    )
                                    if (resBody != null) put("text", resBody)
                                }
                            }
                            putJsonObject("timings") {
                                put("send", 0)
                                put("wait", log.durationMs ?: 0L)
                                put("receive", 0)
                            }
                        })
                    }
                })
            }
        }
        return json.encodeToString(root)
    }

    fun toQaSummary(
        logs: List<NetworkLog>,
        events: List<TraceEvent>,
    ): String = buildString {
        val failedLogs = logs.filter { it.isClientError || it.isServerOrNetworkError }
        val crashes = events.filter { it.type == TraceEventType.CRASH }
        val anrs = events.filter { it.type == TraceEventType.ANR }

        appendLine("=== App Trace Summary ===")
        appendLine("API Calls: ${logs.size} (Failed: ${failedLogs.size})")
        appendLine("Crashes: ${crashes.size}")
        appendLine("ANRs: ${anrs.size}")
        appendLine("Events: ${events.size - crashes.size - anrs.size}")

        if (crashes.isNotEmpty()) {
            appendLine("\n--- Crashes ---")
            crashes.forEach { appendLine("• ${it.title} (${it.subtitle})") }
        }
        if (anrs.isNotEmpty()) {
            appendLine("\n--- ANRs ---")
            anrs.forEach { appendLine("• ${it.title} [${it.secondaryLabel}]") }
        }
        if (failedLogs.isNotEmpty()) {
            appendLine("\n--- Failed Requests ---")
            failedLogs.forEach {
                val reason = it.error ?: it.statusMessage.orEmpty()
                val dur = it.durationMs?.let { ms -> " · ${ms}ms" }.orEmpty()
                appendLine("• [${it.statusCode ?: "ERROR"}] ${it.method} ${it.url}$dur ${if (reason.isNotBlank()) "($reason)" else ""}".trim())
            }
        }
    }.trim()

    private fun sanitizeHeaders(headers: Map<String, String>): Map<String, String> {
        return headers.mapValues { (key, value) ->
            if (key.lowercase() in AppTraceConstants.DEFAULT_REDACTED_HEADERS) {
                AppTraceConstants.REDACTED_PLACEHOLDER
            } else {
                value
            }
        }
    }

    private fun parseQueryParams(url: String): List<Pair<String, String>> {
        val queryStart = url.indexOf('?')
        if (queryStart < 0 || queryStart == url.length - 1) return emptyList()
        val raw = url.substring(queryStart + 1)
        if (raw.isBlank()) return emptyList()
        return raw.split("&").mapNotNull { pair ->
            if (pair.isBlank()) return@mapNotNull null
            val idx = pair.indexOf('=')
            if (idx < 0) {
                pair to ""
            } else {
                pair.substring(0, idx) to pair.substring(idx + 1)
            }
        }
    }
}
