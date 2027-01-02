package com.apptrace

import com.apptrace.core.config.AppTraceConfig
import com.apptrace.core.model.DbStoreType
import com.apptrace.core.model.DbTable
import com.apptrace.core.model.MockRule
import com.apptrace.domain.listener.AppTraceCrashListener
import com.apptrace.domain.model.TraceEvent
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse

class AppTraceNoOpTest {

    @Test
    fun initSetsConfigDisabledAndStoresCrashListener() {
        var crashHandled = false
        val listener = AppTraceCrashListener { throwable, event ->
            crashHandled = true
        }

        AppTrace.init(
            context = dummyContext(),
            config = AppTraceConfig(enabled = true),
            onCrashListener = listener,
        )

        assertFalse(AppTrace.config.enabled)

        AppTrace.shutdown()
        assertFalse(crashHandled)
    }

    @Test
    fun okHttpInterceptorPassesThroughWithoutModifyingRequests() {
        val server = MockWebServer()
        server.enqueue(MockResponse().setResponseCode(200).setBody("OK"))
        server.start()

        val client = OkHttpClient.Builder()
            .addInterceptor(AppTrace.okhttpInterceptor())
            .build()

        val request = Request.Builder().url(server.url("/test")).build()
        val response = client.newCall(request).execute()

        assertEquals(200, response.code)
        assertEquals("OK", response.body?.string())

        server.shutdown()
    }

    @Test
    fun allNoOpMethodsExecuteWithoutException() {
        AppTrace.logEvent("test_event", subtitle = "sub", meta = "meta", details = "det")
        AppTrace.logCrash(RuntimeException("test"), subtitle = "sub", meta = "meta")
        AppTrace.logAnr("ANR test", blockedMs = 5000L, subtitle = "sub", stackTrace = "st")
        AppTrace.trackRecomposition("TestScreen", tag = "tag")
        AppTrace.watchLeak(Any(), reason = "test")
        AppTrace.recordScreen("HomeScreen", event = "RESUMED", durationMs = 100L)

        val rule = MockRule(id = "r1", method = "GET", pathPattern = "/v1/users")
        AppTrace.addMockRule(rule)
        AppTrace.toggleMockRule("r1")
        AppTrace.removeMockRule("r1")

        val table = DbTable(name = "users", type = DbStoreType.ROOM, updatedAtMillis = 1000L)
        AppTrace.registerDbTable(table)
        AppTrace.refreshDbTables()
        AppTrace.clearDbTable("users")

        AppTrace.pruneExpiredLogs()
        AppTrace.clearAll()
    }

    private fun dummyContext(): android.content.Context =
        android.content.ContextWrapper(null)
}
