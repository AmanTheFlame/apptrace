package com.apptrace.feature.inspector.ui

import android.content.res.Configuration
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Tab
import androidx.compose.material3.TabRow
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.tooling.preview.Preview
import com.apptrace.core.model.DbStoreType
import com.apptrace.core.model.DbTable
import com.apptrace.core.model.MockRule
import com.apptrace.core.model.NetworkLog
import com.apptrace.platform.AppTrace

@Composable
fun AppTraceInspectorScreen(
    onClose: () -> Unit,
) {
    val logs by AppTrace.logRepository.logs.collectAsState()
    val mockRules by AppTrace.mockRuleRepository.rules.collectAsState()
    val dbTables by AppTrace.localDbRepository.tables.collectAsState()

    AppTraceInspectorLayout(
        onClose = onClose,
        logs = logs,
        mockRules = mockRules,
        dbTables = dbTables,
        onClearLogs = { AppTrace.logRepository.clear() },
        onToggleMockRule = { id -> AppTrace.mockRuleRepository.toggle(id) },
        onAddMockRule = {
            val rule = MockRule(
                id = "mock_${System.currentTimeMillis()}",
                method = "GET",
                pathPattern = "/api/v2/users",
                statusCode = 200,
                responseBody = "{\"mocked\":true}",
            )
            AppTrace.mockRuleRepository.add(rule)
        },
        onClearMockRules = { AppTrace.mockRuleRepository.clear() },
        onClearDbTables = { AppTrace.localDbRepository.clearAll() },
        onExportHar = {},
        onClearAllData = {
            AppTrace.logRepository.clear()
            AppTrace.eventRepository.clear()
            AppTrace.mockRuleRepository.clear()
            AppTrace.localDbRepository.clearAll()
        },
    )
}

@Composable
fun AppTraceInspectorLayout(
    onClose: () -> Unit,
    logs: List<NetworkLog>,
    mockRules: List<MockRule>,
    dbTables: List<DbTable>,
    onClearLogs: () -> Unit,
    onToggleMockRule: (String) -> Unit,
    onAddMockRule: () -> Unit,
    onClearMockRules: () -> Unit,
    onClearDbTables: () -> Unit,
    onExportHar: () -> Unit,
    onClearAllData: () -> Unit,
) {
    var selectedTabIndex by remember { mutableIntStateOf(0) }

    MaterialTheme {
        Surface(
            modifier = Modifier.fillMaxSize(),
            color = MaterialTheme.colorScheme.background,
        ) {
            Column(modifier = Modifier.fillMaxSize()) {
                InspectorHeaderBar(onClose = onClose)

                TabRow(selectedTabIndex = selectedTabIndex) {
                    Tab(
                        selected = selectedTabIndex == 0,
                        onClick = { selectedTabIndex = 0 },
                        text = { Text("Feed (${logs.size})") },
                    )
                    Tab(
                        selected = selectedTabIndex == 1,
                        onClick = { selectedTabIndex = 1 },
                        text = { Text("Mocks (${mockRules.size})") },
                    )
                    Tab(
                        selected = selectedTabIndex == 2,
                        onClick = { selectedTabIndex = 2 },
                        text = { Text("Database (${dbTables.size})") },
                    )
                    Tab(
                        selected = selectedTabIndex == 3,
                        onClick = { selectedTabIndex = 3 },
                        text = { Text("Settings") },
                    )
                }

                when (selectedTabIndex) {
                    0 -> InspectorFeedTab(
                        logs = logs,
                        onClearLogs = onClearLogs,
                    )
                    1 -> InspectorMocksTab(
                        mockRules = mockRules,
                        onToggleRule = onToggleMockRule,
                        onAddRule = onAddMockRule,
                        onClearRules = onClearMockRules,
                    )
                    2 -> InspectorDatabaseTab(
                        tables = dbTables,
                        onClearDb = onClearDbTables,
                    )
                    3 -> InspectorSettingsTab(
                        onExportHar = onExportHar,
                        onClearAllData = onClearAllData,
                    )
                }
            }
        }
    }
}

@Preview(showBackground = true, name = "Inspector Screen - Light Mode")
@Preview(showBackground = true, uiMode = Configuration.UI_MODE_NIGHT_YES, name = "Inspector Screen - Dark Mode")
@Composable
fun AppTraceInspectorScreenPreview() {
    AppTraceInspectorLayout(
        onClose = {},
        logs = listOf(
            NetworkLog(
                id = "1",
                method = "GET",
                url = "https://api.example.com/users/profile",
                requestTimeMillis = System.currentTimeMillis(),
                durationMs = 120,
                statusCode = 200,
                statusMessage = "OK",
            ),
        ),
        mockRules = listOf(
            MockRule(
                id = "1",
                method = "GET",
                pathPattern = "/api/v2/users",
                statusCode = 200,
            ),
        ),
        dbTables = listOf(
            DbTable(
                name = "users_cache",
                type = DbStoreType.ROOM,
                columns = listOf("id", "username"),
                rows = listOf(mapOf("id" to "1", "username" to "Amanullah")),
                updatedAtMillis = System.currentTimeMillis(),
            ),
        ),
        onClearLogs = {},
        onToggleMockRule = {},
        onAddMockRule = {},
        onClearMockRules = {},
        onClearDbTables = {},
        onExportHar = {},
        onClearAllData = {},
    )
}
