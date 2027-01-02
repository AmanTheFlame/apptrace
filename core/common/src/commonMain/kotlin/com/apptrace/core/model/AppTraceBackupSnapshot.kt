package com.apptrace.core.model

import com.apptrace.core.format.AppTraceConstants
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

/**
 * Versioned JSON snapshot stored in user storage.
 */
@Serializable
data class AppTraceBackupSnapshot(
    val version: Int = AppTraceConstants.EXTERNAL_BACKUP_VERSION,
    val packageName: String = "",
    val createdAtMillis: Long = 0L,
    val networkLogs: List<NetworkLog> = emptyList(),
    val traceEvents: List<TraceEvent> = emptyList(),
    val dbTables: List<DbTable> = emptyList(),
    val mockRules: List<MockRule> = emptyList(),
    val seenItemIds: Set<String> = emptySet(),
    val settings: AppTraceSettings? = null,
)

/**
 * Encodes and decodes [AppTraceBackupSnapshot] JSON payloads with optional header redaction.
 */
object AppTraceBackupCodec {
    private val safeNameRegex = Regex(pattern = "[^a-zA-Z0-9._-]")
    private val json = Json {
        ignoreUnknownKeys = true
        encodeDefaults = true
    }

    fun backupFileName(packageName: String): String {
        val cleaned = packageName.trim()
            .replace(regex = safeNameRegex, replacement = "_")
            .trim('_')
            .ifEmpty { "app" }
        return "${AppTraceConstants.EXTERNAL_BACKUP_FILE_PREFIX}${cleaned}${AppTraceConstants.EXTERNAL_BACKUP_FILE_SUFFIX}"
    }

    private const val MAX_BACKUP_BODY_CHARS = 10_000
    private const val MAX_BACKUP_LOGS_COUNT = 200

    fun encode(
        snapshot: AppTraceBackupSnapshot,
        redactSensitiveHeaders: Boolean,
        extraRedactedHeaders: Set<String> = emptySet(),
    ): String {
        return runCatching {
            val keysToRedact = if (redactSensitiveHeaders) {
                (AppTraceConstants.DEFAULT_REDACTED_HEADERS + extraRedactedHeaders)
                    .map { it.trim().lowercase() }
                    .filter { it.isNotEmpty() }
                    .toSet()
            } else null

            val cappedLogs = snapshot.networkLogs.take(MAX_BACKUP_LOGS_COUNT)
            val sanitizedLogs = cappedLogs.map { log ->
                val reqH = if (keysToRedact != null) redactHeaders(headers = log.requestHeaders, keysToRedact = keysToRedact) else log.requestHeaders
                val resH = if (keysToRedact != null) redactHeaders(headers = log.responseHeaders, keysToRedact = keysToRedact) else log.responseHeaders
                val reqB = log.requestBody?.let { truncateBodyForBackup(body = it) }
                val resB = log.responseBody?.let { truncateBodyForBackup(body = it) }
                log.copy(
                    requestHeaders = reqH,
                    responseHeaders = resH,
                    requestBody = reqB,
                    responseBody = resB,
                )
            }
            json.encodeToString(
                serializer = AppTraceBackupSnapshot.serializer(),
                value = snapshot.copy(networkLogs = sanitizedLogs),
            )
        }.getOrElse {
            "{}"
        }
    }

    private fun truncateBodyForBackup(body: String): String {
        if (body.length <= MAX_BACKUP_BODY_CHARS) return body
        return body.take(n = MAX_BACKUP_BODY_CHARS) + "\n... [Truncated for Backup]"
    }

    fun decode(rawJson: String): AppTraceBackupSnapshot? {
        if (rawJson.isBlank()) return null
        return runCatching {
            val parsed = json.decodeFromString(
                deserializer = AppTraceBackupSnapshot.serializer(),
                string = rawJson,
            )
            if (parsed.version !in 1..AppTraceConstants.EXTERNAL_BACKUP_VERSION) {
                null
            } else {
                parsed
            }
        }.getOrNull()
    }

    fun totalItemCount(snapshot: AppTraceBackupSnapshot): Int =
        snapshot.networkLogs.size +
            snapshot.traceEvents.size +
            snapshot.dbTables.size +
            snapshot.mockRules.size

    private fun redactHeaders(
        headers: Map<String, String>,
        keysToRedact: Set<String>,
    ): Map<String, String> = headers.mapValues { (key, value) ->
        if (key.trim().lowercase() in keysToRedact) {
            AppTraceConstants.REDACTED_PLACEHOLDER
        } else {
            value
        }
    }
}
