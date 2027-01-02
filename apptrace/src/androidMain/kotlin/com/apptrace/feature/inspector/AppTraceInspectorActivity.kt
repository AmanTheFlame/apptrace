package com.apptrace.feature.inspector

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import com.apptrace.feature.inspector.ui.AppTraceInspectorScreen

/**
 * Main Android Activity hosting the AppTrace inspector interface.
 */
class AppTraceInspectorActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            AppTraceInspectorScreen(
                onClose = { finish() },
            )
        }
    }
}
