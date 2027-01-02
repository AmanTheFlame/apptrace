package com.apptrace.core.platform

import platform.darwin.NSObject

actual class PlatformContext(val nsObject: NSObject = NSObject())

actual fun getPlatformName(): String = "iOS"
