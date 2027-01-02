package com.apptrace.feature.inspector.ui

import android.content.res.Configuration
import androidx.compose.foundation.background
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
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.apptrace.core.model.DbStoreType
import com.apptrace.core.model.DbTable

@Composable
fun InspectorDatabaseTab(
    tables: List<DbTable>,
    onClearDb: () -> Unit,
) {
    var selectedTableIndex by remember { mutableIntStateOf(0) }

    Column(modifier = Modifier.fillMaxSize()) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                text = "Database Tables (${tables.size})",
                fontWeight = FontWeight.Bold,
                fontSize = 16.sp,
            )
            OutlinedButton(onClick = onClearDb) {
                Text("Clear All")
            }
        }

        if (tables.isEmpty()) {
            Box(
                modifier = Modifier.fillMaxSize(),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = "No database tables scanned",
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    fontSize = 14.sp,
                )
            }
        } else {
            LazyRow(
                contentPadding = PaddingValues(horizontal = 16.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                items(tables.indices.toList()) { index ->
                    val table = tables[index]
                    FilterChip(
                        selected = selectedTableIndex == index,
                        onClick = { selectedTableIndex = index },
                        label = { Text("${table.name} (${table.type.name})") },
                    )
                }
            }

            Spacer(modifier = Modifier.height(12.dp))

            val currentTable = tables.getOrNull(selectedTableIndex) ?: tables.first()
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 16.dp),
            ) {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    colors = CardDefaults.cardColors(
                        containerColor = MaterialTheme.colorScheme.surfaceVariant,
                    ),
                ) {
                    Column(modifier = Modifier.padding(12.dp)) {
                        Text(
                            text = "Columns: ${currentTable.columns.joinToString(", ")}",
                            fontWeight = FontWeight.SemiBold,
                            fontSize = 12.sp,
                        )
                        Spacer(modifier = Modifier.height(8.dp))
                        currentTable.rows.forEachIndexed { rowIndex, row ->
                            Box(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .background(
                                        MaterialTheme.colorScheme.surface,
                                        shape = RoundedCornerShape(4.dp),
                                    )
                                    .padding(8.dp),
                            ) {
                                Text(
                                    text = "Row #${rowIndex + 1}: $row",
                                    fontFamily = FontFamily.Monospace,
                                    fontSize = 11.sp,
                                )
                            }
                            Spacer(modifier = Modifier.height(4.dp))
                        }
                    }
                }
            }
        }
    }
}

@Preview(showBackground = true, name = "Database Tab Light Mode")
@Preview(showBackground = true, uiMode = Configuration.UI_MODE_NIGHT_YES, name = "Database Tab Dark Mode")
@Composable
fun InspectorDatabaseTabPreview() {
    MaterialTheme {
        InspectorDatabaseTab(
            tables = listOf(
                DbTable(
                    name = "users_cache",
                    type = DbStoreType.ROOM,
                    columns = listOf("id", "username"),
                    rows = listOf(mapOf("id" to "1", "username" to "Amanullah")),
                    updatedAtMillis = System.currentTimeMillis(),
                ),
            ),
            onClearDb = {},
        )
    }
}
