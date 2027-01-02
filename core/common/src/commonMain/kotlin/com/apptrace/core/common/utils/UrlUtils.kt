package com.apptrace.core.common.utils

/**
 * Pure Kotlin URL / query helpers shared across domain, network, and UI modules.
 */
object UrlUtils {
    fun extractHost(url: String): String {
        if (url.isBlank()) return ""
        return runCatching {
            val withoutScheme = url.substringAfter("://", url)
            withoutScheme.substringBefore('/').substringBefore('?').substringBefore(':')
        }.getOrDefault("")
    }

    fun extractPathWithQuery(url: String): String {
        if (url.isBlank()) return "/"
        return runCatching {
            val withoutScheme = url.substringAfter("://", url)
            val pathIndex = withoutScheme.indexOf('/')
            if (pathIndex < 0) "/" else "/" + withoutScheme.substring(pathIndex)
        }.getOrDefault(url)
    }

    fun parseQueryParams(url: String): List<Pair<String, String>> {
        val raw = url.substringAfter('?', "")
        if (raw.isBlank() || raw == url) return emptyList()
        return raw.split("&").mapNotNull { pair ->
            if (pair.isBlank()) return@mapNotNull null
            val idx = pair.indexOf('=')
            if (idx < 0) pair to "" else pair.substring(0, idx) to pair.substring(idx + 1)
        }
    }

    fun stripQuery(path: String): String =
        path.substringBefore("?").trim()
}
