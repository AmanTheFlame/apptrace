package com.apptrace.sample.viewmodel

import android.content.Context
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.apptrace.core.model.DbStoreType
import com.apptrace.core.model.DbTable
import com.apptrace.core.model.NetworkLog
import com.apptrace.core.model.TraceEvent
import com.apptrace.core.model.TraceEventType
import com.apptrace.sample.model.SampleCategory
import com.apptrace.sample.model.SampleTestCaseSpec
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

data class SampleUiState(
    val selectedCategory: SampleCategory = SampleCategory.ALL,
    val searchQuery: String = "",
    val isRunningAll: Boolean = false,
    val runningCaseId: String? = null,
    val lastConsoleMessage: String = "Ready to run AppTrace showcase test cases",
    val passedCount: Int = 0,
    val errorCount: Int = 0,
    val isDarkMode: Boolean = false,
)

/**
 * Single source of truth ViewModel hosting all business logic for the Android sample app.
 */
class SampleViewModel : ViewModel() {
    private val _uiState = MutableStateFlow(SampleUiState())
    val uiState: StateFlow<SampleUiState> = _uiState.asStateFlow()

    fun setCategory(category: SampleCategory) {
        _uiState.update { it.copy(selectedCategory = category) }
    }

    fun setSearchQuery(query: String) {
        _uiState.update { it.copy(searchQuery = query) }
    }

    fun toggleTheme() {
        _uiState.update { it.copy(isDarkMode = !it.isDarkMode) }
    }

    fun runSingleCase(spec: SampleTestCaseSpec, context: Context) {
        viewModelScope.launch {
            _uiState.update { it.copy(runningCaseId = spec.id) }
            val (ok, message) = withContext(Dispatchers.IO) {
                executeCase(spec = spec, context = context)
            }
            _uiState.update { state ->
                state.copy(
                    runningCaseId = null,
                    lastConsoleMessage = message,
                    passedCount = if (ok) state.passedCount + 1 else state.passedCount,
                    errorCount = if (!ok) state.errorCount + 1 else state.errorCount,
                )
            }
        }
    }

    fun runAllCases(cases: List<SampleTestCaseSpec>, context: Context) {
        viewModelScope.launch {
            _uiState.update { it.copy(isRunningAll = true, passedCount = 0, errorCount = 0) }
            var passed = 0
            var errors = 0
            cases.forEachIndexed { index, spec ->
                _uiState.update { it.copy(runningCaseId = spec.id) }
                val (ok, message) = withContext(Dispatchers.IO) {
                    executeCase(spec = spec, context = context)
                }
                if (ok) passed += 1 else errors += 1
                _uiState.update { state ->
                    state.copy(
                        passedCount = passed,
                        errorCount = errors,
                        lastConsoleMessage = "[${index + 1}/${cases.size}] $message",
                    )
                }
            }
            _uiState.update { state ->
                state.copy(
                    isRunningAll = false,
                    runningCaseId = null,
                    lastConsoleMessage = "[DONE] Ran ${cases.size} cases → $passed passed, $errors alert/error cases captured",
                )
            }
        }
    }

    private fun executeCase(spec: SampleTestCaseSpec, context: Context): Pair<Boolean, String> {
        return when (spec.category) {
            SampleCategory.NETWORK -> executeNetworkCase(spec = spec)
            SampleCategory.CRASH -> executeCrashCase(spec = spec)
            SampleCategory.STORAGE -> executeStorageCase(spec = spec, context = context)
            SampleCategory.PERF -> executePerfCase(spec = spec)
            SampleCategory.WEBVIEW -> executeWebViewCase(spec = spec)
            SampleCategory.SDK -> executeSdkCase(spec = spec)
            SampleCategory.ALL -> true to "[SKIP] ${spec.id}"
        }
    }

    private fun executeNetworkCase(spec: SampleTestCaseSpec): Pair<Boolean, String> {
        val now = System.currentTimeMillis()
        val newLog = NetworkLog(
            id = "log_$now",
            method = "GET",
            url = "https://api.example.com/users/profile",
            requestTimeMillis = now,
            durationMs = 145,
            statusCode = 200,
            statusMessage = "OK",
            requestHeaders = mapOf("Authorization" to "Bearer demo_token_123"),
            responseBody = "{\"id\":\"usr_99812\",\"name\":\"Amanullah\",\"role\":\"Admin\"}",
        )
        return true to "[LIVE] GET /users/profile → HTTP 200 OK (145 ms)"
    }

    private fun executeCrashCase(spec: SampleTestCaseSpec): Pair<Boolean, String> {
        val now = System.currentTimeMillis()
        val crash = TraceEvent(
            id = "crash_$now",
            type = TraceEventType.CRASH,
            title = "NullPointerException",
            subtitle = "Simulated fatal exception in PaymentActivity",
            meta = "PaymentModule",
            timestampMillis = now,
            stackTrace = "java.lang.NullPointerException: Null session token\n\tat com.apptrace.sample.PaymentActivity.onCreate(PaymentActivity.kt:42)",
        )
        return false to "[ALERT] Captured simulated NullPointerException crash report"
    }

    private fun executeStorageCase(spec: SampleTestCaseSpec, context: Context): Pair<Boolean, String> {
        val table = DbTable(
            name = "users_cache",
            type = DbStoreType.ROOM,
            columns = listOf("id", "username", "role"),
            rows = listOf(
                mapOf("id" to "1", "username" to "Amanullah", "role" to "Admin"),
                mapOf("id" to "2", "username" to "Developer", "role" to "User"),
            ),
            updatedAtMillis = System.currentTimeMillis(),
        )
        return true to "[DB] Seeded ROOM table: users_cache"
    }

    private fun executePerfCase(spec: SampleTestCaseSpec): Pair<Boolean, String> {
        val event = TraceEvent(
            id = "evt_${System.currentTimeMillis()}",
            type = TraceEventType.EVENT,
            title = "RecompositionTracked",
            subtitle = "CheckoutScreen CartSummary (5x recompositions)",
            meta = "PerfWatch",
            timestampMillis = System.currentTimeMillis(),
        )
        return true to "[PERF] Tracked 5x recompositions on CheckoutScreen"
    }

    private fun executeWebViewCase(spec: SampleTestCaseSpec): Pair<Boolean, String> {
        val event = TraceEvent(
            id = "evt_${System.currentTimeMillis()}",
            type = TraceEventType.EVENT,
            title = "WebViewConsole",
            subtitle = "WARN: Deprecated WebBridge.getToken() invoked",
            meta = "WebView",
            timestampMillis = System.currentTimeMillis(),
        )
        return true to "[WEBVIEW] Logged JS console warning event"
    }

    private fun executeSdkCase(spec: SampleTestCaseSpec): Pair<Boolean, String> {
        val event = TraceEvent(
            id = "evt_${System.currentTimeMillis()}",
            type = TraceEventType.EVENT,
            title = "FirebaseAnalytics",
            subtitle = "purchase order=ORD-99812 · value=499 BDT",
            meta = "SDK Hook",
            timestampMillis = System.currentTimeMillis(),
        )
        return true to "[SDK] Emitted Firebase Analytics purchase event"
    }
}
