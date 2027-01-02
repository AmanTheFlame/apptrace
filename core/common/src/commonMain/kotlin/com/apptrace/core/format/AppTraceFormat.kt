package com.apptrace.core.format

import com.apptrace.core.common.extensions.safeFileSlug
import kotlinx.datetime.Clock

/** Shared formatting helpers for duration, byte sizes, timestamps, and export filenames. */
object AppTraceFormat {
    fun duration(durationMs: Long?): String {
        if (durationMs == null || durationMs <= 0) return "--"
        return if (durationMs < 1000) "$durationMs ms"
        else "${((durationMs / 100.0).toInt() / 10.0)} s"
    }

    fun bytes(size: Long?): String {
        if (size == null || size <= 0) return "0 B"
        return when {
            size < 1024 -> "$size B"
            size < 1024 * 1024 -> "${((size / 1024.0 * 10).toInt() / 10.0)} KB"
            else -> "${((size / (1024.0 * 1024.0) * 10).toInt() / 10.0)} MB"
        }
    }

    fun time(epochMillis: Long): String {
        if (epochMillis <= 0) return "--:--:--"
        val seconds = (epochMillis / 1000) % 86400
        val hours = (seconds / 3600) % 24
        val minutes = (seconds / 60) % 60
        val secs = seconds % 60
        return "${hours.toString().padStart(2, '0')}:${minutes.toString().padStart(2, '0')}:${secs.toString().padStart(2, '0')}"
    }

    fun timeWithMillis(epochMillis: Long): String {
        if (epochMillis <= 0) return "--:--:--.---"
        val millis = epochMillis % 1000
        return "${time(epochMillis)}.${millis.toString().padStart(3, '0')}"
    }

    fun dateTimeWithMillis(epochMillis: Long): String = timeWithMillis(epochMillis)
    fun shortDateTime(epochMillis: Long): String = time(epochMillis)
    fun isoUtcTimestamp(epochMillis: Long): String = timeWithMillis(epochMillis)
    fun javaDateTime(epochMillis: Long): String = timeWithMillis(epochMillis)
    fun fullDateTime(epochMillis: Long): String = timeWithMillis(epochMillis)

    fun safeFilename(prefix: String, extension: String, timestampMillis: Long = Clock.System.now().toEpochMilliseconds()): String {
        val clean = prefix.safeFileSlug()
        return "apptrace_${clean}_${timestampMillis}.$extension"
    }
}
