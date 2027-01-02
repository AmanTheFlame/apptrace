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
fun EventsTabContent(
    onAddEvent: () -> Unit,
    onAddCrash: () -> Unit,
    onClearEvents: () -> Unit,
) {
    Column {
        Text("Crash & Analytics Tracking Actions", fontWeight = FontWeight.Bold, fontSize = 16.sp)
        Spacer(modifier = Modifier.height(12.dp))
        Button(onClick = onAddEvent, modifier = Modifier.fillMaxWidth()) {
            Text("Log Analytics Event")
        }
        Spacer(modifier = Modifier.height(8.dp))
        Button(onClick = onAddCrash, modifier = Modifier.fillMaxWidth()) {
            Text("Log Simulated Crash Event")
        }
        Spacer(modifier = Modifier.height(8.dp))
        OutlinedButton(onClick = onClearEvents, modifier = Modifier.fillMaxWidth()) {
            Text("Clear Captured Trace Events")
        }
    }
}

@Preview(showBackground = true, name = "Events Tab Light Mode")
@Preview(showBackground = true, uiMode = Configuration.UI_MODE_NIGHT_YES, name = "Events Tab Dark Mode")
@Composable
fun EventsTabContentPreview() {
    MaterialTheme {
        EventsTabContent(
            onAddEvent = {},
            onAddCrash = {},
            onClearEvents = {},
        )
    }
}
