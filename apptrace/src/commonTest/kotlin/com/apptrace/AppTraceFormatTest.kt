package com.apptrace

import com.apptrace.core.format.AppTraceFormat
import kotlin.test.Test
import kotlin.test.assertEquals

class AppTraceFormatTest {

    @Test
    fun testBytesFormatting() {
        assertEquals("0 B", AppTraceFormat.bytes(0))
        assertEquals("0 B", AppTraceFormat.bytes(-10))
        assertEquals("500 B", AppTraceFormat.bytes(500))
        assertEquals("1.5 KB", AppTraceFormat.bytes(1536))
        assertEquals("2.0 MB", AppTraceFormat.bytes(2097152))
    }

    @Test
    fun testDurationFormatting() {
        assertEquals("--", AppTraceFormat.duration(null))
        assertEquals("--", AppTraceFormat.duration(-1))
        assertEquals("250 ms", AppTraceFormat.duration(250))
        assertEquals("1.5 s", AppTraceFormat.duration(1500))
    }

    @Test
    fun testTimeFormattingInvalid() {
        assertEquals("--:--:--", AppTraceFormat.time(0))
        assertEquals("--:--:--.---", AppTraceFormat.timeWithMillis(0))
    }
}
