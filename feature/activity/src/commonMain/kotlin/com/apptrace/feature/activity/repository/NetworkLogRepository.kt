package com.apptrace.feature.activity.repository

import com.apptrace.core.model.NetworkLog
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow

/** Repository contract for captured HTTP transactions. */
interface NetworkLogRepository {
    val logs: StateFlow<List<NetworkLog>>
    val isLoaded: StateFlow<Boolean> get() = MutableStateFlow(value = true)
    var maxLogs: Int
    fun add(log: NetworkLog)
    fun removeByIds(ids: Set<String>) = Unit
    fun clear()

    suspend fun loadBodies(log: NetworkLog): NetworkLog = log
}
