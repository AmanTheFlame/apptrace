package com.apptrace.core.common.utils

import kotlin.contracts.ExperimentalContracts
import kotlin.contracts.InvocationKind
import kotlin.contracts.contract
import platform.Foundation.NSRecursiveLock

@PublishedApi
internal val iosGlobalLock: NSRecursiveLock = NSRecursiveLock()

@OptIn(ExperimentalContracts::class)
actual inline fun <R> synchronized(lock: Any, block: () -> R): R {
    contract {
        callsInPlace(block, InvocationKind.EXACTLY_ONCE)
    }
    iosGlobalLock.lock()
    try {
        return block()
    } finally {
        iosGlobalLock.unlock()
    }
}
