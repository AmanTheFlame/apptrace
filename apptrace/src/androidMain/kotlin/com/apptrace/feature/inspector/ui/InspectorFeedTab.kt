package com.apptrace.feature.inspector.ui

import android.content.res.Configuration
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.apptrace.core.format.AppTraceFormat
import com.apptrace.core.model.NetworkLog

@Composable
fun InspectorFeedTab(
    logs: List<NetworkLog>,
    onClearLogs: () -> Unit,
) {
    var searchQuery by remember { mutableStateOf("") }
    var selectedMethodFilter by remember { mutableStateOf("ALL") }
    var selectedLog by remember { mutableStateOf<NetworkLog?>(null) }

    val methodFilters = listOf("ALL", "GET", "POST", "PUT", "DELETE")

    val filteredLogs = remember(logs, searchQuery, selectedMethodFilter) {
        logs.filter { log ->
            val matchesSearch = searchQuery.isBlank() ||
                log.url.contains(searchQuery, ignoreCase = true) ||
                (log.responseBody?.contains(searchQuery, ignoreCase = true) == true)
            val matchesMethod = selectedMethodFilter == "ALL" ||
                log.method.equals(selectedMethodFilter, ignoreCase = true)
            matchesSearch && matchesMethod
        }
    }

    Column(modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 8.dp),
        ) {
            OutlinedTextField(
                value = searchQuery,
                onValueChange = { searchQuery = it },
                modifier = Modifier.fillMaxWidth(),
                placeholder = { Text("Search endpoint URL or payload body…") },
                singleLine = true,
            )

            Spacer(modifier = Modifier.height(8.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    items(methodFilters) { method ->
                        FilterChip(
                            selected = selectedMethodFilter == method,
                            onClick = { selectedMethodFilter = method },
                            label = { Text(method, fontSize = 11.sp) },
                        )
                    }
                }
                OutlinedButton(onClick = onClearLogs) {
                    Text("Clear", fontSize = 12.sp)
                }
            }
        }

        if (filteredLogs.isEmpty()) {
            Box(
                modifier = Modifier.fillMaxSize(),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = if (logs.isEmpty()) "No captured network requests yet" else "No matching transactions found",
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    fontSize = 14.sp,
                )
            }
        } else {
            LazyColumn(
                contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                items(filteredLogs, key = { it.id }) { log ->
                    NetworkLogCard(log = log, onClick = { selectedLog = log })
                }
            }
        }
    }

    selectedLog?.let { log ->
        NetworkLogDetailSheet(
            log = log,
            onDismiss = { selectedLog = null },
        )
    }
}

@Composable
private fun NetworkLogCard(
    log: NetworkLog,
    onClick: () -> Unit,
) {
    val methodColor = when (log.method.uppercase()) {
        "GET" -> Color(0xFF4CAF50)
        "POST" -> Color(0xFF2196F3)
        "PUT" -> Color(0xFFFF9800)
        "DELETE" -> Color(0xFFF44336)
        else -> MaterialTheme.colorScheme.primary
    }

    val statusColor = if ((log.statusCode ?: 0) in 200..299) Color(0xFF4CAF50) else Color(0xFFF44336)

    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable { onClick() },
        colors = CardDefaults.cardColors(
            containerColor = MaterialTheme.colorScheme.surfaceVariant,
        ),
    ) {
        Column(modifier = Modifier.padding(12.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .background(methodColor, shape = RoundedCornerShape(4.dp))
                            .padding(horizontal = 6.dp, vertical = 2.dp),
                    ) {
                        Text(
                            text = log.method.uppercase(),
                            color = Color.White,
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                        )
                    }
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(
                        text = if (log.statusCode != null) "${log.statusCode} ${log.statusMessage}" else "Pending",
                        color = statusColor,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold,
                    )
                }
                Text(
                    text = "${log.durationMs} ms • ${AppTraceFormat.time(log.requestTimeMillis)}",
                    fontSize = 11.sp,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            Spacer(modifier = Modifier.height(6.dp))
            Text(
                text = log.url,
                fontSize = 13.sp,
                fontFamily = FontFamily.Monospace,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

@Preview(showBackground = true, name = "Feed Tab Light Mode")
@Preview(showBackground = true, uiMode = Configuration.UI_MODE_NIGHT_YES, name = "Feed Tab Dark Mode")
@Composable
fun InspectorFeedTabPreview() {
    MaterialTheme {
        InspectorFeedTab(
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
                NetworkLog(
                    id = "2",
                    method = "POST",
                    url = "https://api.example.com/orders/checkout",
                    requestTimeMillis = System.currentTimeMillis(),
                    durationMs = 350,
                    statusCode = 401,
                    statusMessage = "Unauthorized",
                ),
            ),
            onClearLogs = {},
        )
    }
}
