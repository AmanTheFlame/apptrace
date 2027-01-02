package com.apptrace.feature.inspector.ui

import android.content.res.Configuration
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
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.apptrace.core.model.MockRule

@Composable
fun InspectorMocksTab(
    mockRules: List<MockRule>,
    onToggleRule: (String) -> Unit,
    onAddRule: () -> Unit,
    onClearRules: () -> Unit,
) {
    Column(modifier = Modifier.fillMaxSize()) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                text = "Mock Rules (${mockRules.size})",
                fontWeight = FontWeight.Bold,
                fontSize = 16.sp,
            )
            Row {
                Button(onClick = onAddRule) {
                    Text("+ Add Rule")
                }
                Spacer(modifier = Modifier.padding(start = 8.dp))
                OutlinedButton(onClick = onClearRules) {
                    Text("Clear")
                }
            }
        }

        if (mockRules.isEmpty()) {
            Box(
                modifier = Modifier.fillMaxSize(),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = "No active API mock rules configured",
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    fontSize = 14.sp,
                )
            }
        } else {
            LazyColumn(
                contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                items(mockRules, key = { it.id }) { rule ->
                    MockRuleCard(rule = rule, onToggle = { onToggleRule(rule.id) })
                }
            }
        }
    }
}

@Composable
private fun MockRuleCard(
    rule: MockRule,
    onToggle: () -> Unit,
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        colors = CardDefaults.cardColors(
            containerColor = MaterialTheme.colorScheme.surfaceVariant,
        ),
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(12.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        text = rule.method,
                        fontWeight = FontWeight.Bold,
                        color = MaterialTheme.colorScheme.primary,
                        fontSize = 12.sp,
                    )
                    Spacer(modifier = Modifier.padding(start = 6.dp))
                    Text(
                        text = "→ HTTP ${rule.statusCode}",
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold,
                    )
                }
                Spacer(modifier = Modifier.height(4.dp))
                Text(
                    text = rule.pathPattern,
                    fontFamily = FontFamily.Monospace,
                    fontSize = 12.sp,
                )
            }
            Switch(
                checked = rule.enabled,
                onCheckedChange = { onToggle() },
            )
        }
    }
}

@Preview(showBackground = true, name = "Mocks Tab Light Mode")
@Preview(showBackground = true, uiMode = Configuration.UI_MODE_NIGHT_YES, name = "Mocks Tab Dark Mode")
@Composable
fun InspectorMocksTabPreview() {
    MaterialTheme {
        InspectorMocksTab(
            mockRules = listOf(
                MockRule(
                    id = "1",
                    method = "GET",
                    pathPattern = "/api/v2/users",
                    statusCode = 200,
                    enabled = true,
                ),
            ),
            onToggleRule = {},
            onAddRule = {},
            onClearRules = {},
        )
    }
}
