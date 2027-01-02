package com.apptrace

import com.apptrace.core.export.HarFormatter
import com.apptrace.core.model.TraceEvent
import com.apptrace.core.model.TraceEventType
import com.apptrace.core.model.NetworkLog
import com.apptrace.data.repository.InMemoryNetworkLogRepository
import com.apptrace.core.model.MockRule
import com.apptrace.feature.mock.repository.InMemoryMockRuleRepository
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class MockRuleAndLogTest {

    @Test
    fun testMockRuleMatching() {
        val rule = MockRule(
            id = "rule-1",
            method = "GET",
            pathPattern = "api/users",
            statusCode = 200,
            responseBody = "{\"status\":\"ok\"}",
        )

        assertTrue(rule.matches("GET", "https://example.com/api/users"))
        assertTrue(!rule.matches("POST", "https://example.com/api/users"))
        assertTrue(!rule.matches("GET", "https://example.com/api/posts"))
    }

    @Test
    fun testMockRuleRepository() {
        val repo = InMemoryMockRuleRepository()
        val rule = MockRule(
            id = "rule-1",
            method = "GET",
            pathPattern = "users",
        )

        repo.add(rule)
        assertEquals(1, repo.rules.value.size)

        val match = repo.findMatch("GET", "https://example.com/users")
        assertNotNull(match)
        assertEquals("rule-1", match.id)

        val noMatch = repo.findMatch("POST", "https://example.com/other")
        assertNull(noMatch)
    }

    @Test
    fun testInMemoryNetworkLogRepository() {
        val repo = InMemoryNetworkLogRepository(maxLogs = 2)
        val log1 = NetworkLog(id = "1", method = "GET", url = "https://a.com", requestTimeMillis = 100)
        val log2 = NetworkLog(id = "2", method = "POST", url = "https://b.com", requestTimeMillis = 200)
        val log3 = NetworkLog(id = "3", method = "GET", url = "https://c.com", requestTimeMillis = 300)

        repo.add(log1)
        repo.add(log2)
        repo.add(log3)

        assertEquals(2, repo.logs.value.size)
        assertEquals("3", repo.logs.value[0].id)
        assertEquals("2", repo.logs.value[1].id)
    }

    @Test
    fun testHarFormatterAndQaSummary() {
        val logs = listOf(
            NetworkLog(
                id = "1",
                method = "GET",
                url = "https://api.example.com/data",
                requestTimeMillis = 1000,
                statusCode = 200,
                durationMs = 150,
            )
        )
        val events = listOf(
            TraceEvent(
                id = "e1",
                type = TraceEventType.EVENT,
                title = "User Logged In",
                timestampMillis = 1000,
            )
        )

        val harJson = HarFormatter.toHar(logs)
        assertTrue(harJson.contains("api.example.com"))

        val summary = HarFormatter.toQaSummary(logs, events)
        assertTrue(summary.contains("API Calls: 1"))
    }
}
