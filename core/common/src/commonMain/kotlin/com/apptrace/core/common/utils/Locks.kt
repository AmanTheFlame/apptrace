package com.apptrace.core.common.utils

expect inline fun <R> synchronized(lock: Any, block: () -> R): R
