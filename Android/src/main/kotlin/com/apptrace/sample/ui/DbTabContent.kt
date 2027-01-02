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
fun DbTabContent(
    onSeedDb: () -> Unit,
    onClearDb: () -> Unit,
) {
    Column {
        Text("Local Database & Preferences Inspection", fontWeight = FontWeight.Bold, fontSize = 16.sp)
        Spacer(modifier = Modifier.height(12.dp))
        Button(onClick = onSeedDb, modifier = Modifier.fillMaxWidth()) {
            Text("Seed ROOM Table Snapshot")
        }
        Spacer(modifier = Modifier.height(8.dp))
        OutlinedButton(onClick = onClearDb, modifier = Modifier.fillMaxWidth()) {
            Text("Clear Database Snapshots")
        }
    }
}

@Preview(showBackground = true, name = "DB Tab Light Mode")
@Preview(showBackground = true, uiMode = Configuration.UI_MODE_NIGHT_YES, name = "DB Tab Dark Mode")
@Composable
fun DbTabContentPreview() {
    MaterialTheme {
        DbTabContent(
            onSeedDb = {},
            onClearDb = {},
        )
    }
}
