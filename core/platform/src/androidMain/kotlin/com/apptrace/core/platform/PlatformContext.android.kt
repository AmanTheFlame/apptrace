package com.apptrace.core.platform

import android.content.Context

actual class PlatformContext(val androidContext: Context)

actual fun getPlatformName(): String = "Android"
