package com.apptrace.sample.ui

import android.content.res.Configuration
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun NetworkTabContent(
    onLogSuccess: () -> Unit,
    onLogError: () -> Unit,
    onClearLogs: () -> Unit,
) {
    Column {
        Text("Network Telemetry Actions", fontWeight = FontWeight.Bold, fontSize = 16.sp)
        Spacer(modifier = Modifier.height(12.dp))
        Button(onClick = onLogSuccess, modifier = Modifier.fillMaxWidth()) {
            Text("Simulate GET 200 OK Request")
        }
        Spacer(modifier = Modifier.height(8.dp))
        Button(onClick = onLogError, modifier = Modifier.fillMaxWidth()) {
            Text("Simulate POST 401 Unauthorized Error")
        }
        Spacer(modifier = Modifier.height(8.dp))
        OutlinedButton(onClick = onClearLogs, modifier = Modifier.fillMaxWidth()) {
            Text("Clear Captured Network Logs")
        }
    }
}

@Preview(showBackground = true, name = "Network Tab Light Mode")
@Preview(showBackground = true, uiMode = Configuration.UI_MODE_NIGHT_YES, name = "Network Tab Dark Mode")
@Composable
fun NetworkTabContentPreview() {
    MaterialTheme {
        NetworkTabContent(
            onLogSuccess = {},
            onLogError = {},
            onClearLogs = {},
        )
    }
}
