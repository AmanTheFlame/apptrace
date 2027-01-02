package com.apptrace.sample.ui

import android.content.res.Configuration
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.apptrace.sample.model.SampleBadgeTone
import com.apptrace.sample.model.SampleCategory
import com.apptrace.sample.model.SampleTestCaseSpec

/**
 * Standard test case row component rendered inside Sample App category cards.
 */
@Composable
fun SampleTestCaseRow(
    badge: String,
    badgeFg: Color,
    badgeBg: Color,
    title: String,
    subtitle: String,
    actionLabel: String = "Run",
    onRun: () -> Unit,
) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween,
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(
            verticalArrangement = Arrangement.spacedBy(space = 2.dp),
            modifier = Modifier.weight(weight = 1f, fill = false),
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(space = 6.dp),
            ) {
                Box(
                    modifier = Modifier
                        .background(badgeBg, shape = RoundedCornerShape(4.dp))
                        .padding(horizontal = 6.dp, vertical = 2.dp),
                ) {
                    Text(
                        text = badge,
                        color = badgeFg,
                        fontSize = 9.sp,
                        fontWeight = FontWeight.Bold,
                    )
                }
                Text(
                    text = title,
                    fontSize = 13.sp,
                    fontWeight = FontWeight.SemiBold,
                    color = MaterialTheme.colorScheme.onSurface,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
            Text(
                text = subtitle,
                fontSize = 11.sp,
                fontFamily = FontFamily.Monospace,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
        OutlinedButton(
            onClick = onRun,
            modifier = Modifier.padding(start = 8.dp),
        ) {
            Text(actionLabel)
        }
    }
}

@Preview(showBackground = true, name = "SampleTestCaseRow — Light")
@Preview(showBackground = true, uiMode = Configuration.UI_MODE_NIGHT_YES, name = "SampleTestCaseRow — Dark")
@Composable
fun SampleTestCaseRowPreview() {
    MaterialTheme {
        SampleTestCaseRow(
            badge = "GET 200",
            badgeFg = Color(0xFF4CAF50),
            badgeBg = Color(0xFFE8F5E9),
            title = "JSON Payload (Tree/Raw/Table)",
            subtitle = "/api/v2/users/profile • 9.4 kB",
            onRun = {},
        )
    }
}
