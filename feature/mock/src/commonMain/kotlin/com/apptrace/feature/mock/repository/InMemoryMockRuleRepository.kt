package com.apptrace.feature.mock.repository

import com.apptrace.core.model.MockRule
import com.apptrace.core.model.MultipartPartMetadata
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

/**
 * Thread-safe in-memory implementation of [MockRuleRepository].
 */
class InMemoryMockRuleRepository : MockRuleRepository {
    private val _rules = MutableStateFlow<List<MockRule>>(value = emptyList())
    override val rules: StateFlow<List<MockRule>> = _rules.asStateFlow()

    private val _isLoaded = MutableStateFlow(value = true)
    override val isLoaded: StateFlow<Boolean> = _isLoaded.asStateFlow()

    override fun add(rule: MockRule) {
        _rules.update { current ->
            val withoutDuplicates = current.filterNot { it.id == rule.id }
            listOf(rule) + withoutDuplicates
        }
    }

    override fun toggle(id: String) {
        _rules.update { current ->
            current.map { if (it.id == id) it.copy(enabled = !it.enabled) else it }
        }
    }

    override fun remove(id: String) {
        _rules.update { current ->
            current.filterNot { it.id == id }
        }
    }

    override fun findMatch(method: String, url: String): MockRule? =
        findMatch(method = method, url = url, multipartParts = emptyList())

    override fun findMatch(
        method: String,
        url: String,
        multipartParts: List<MultipartPartMetadata>,
    ): MockRule? =
        _rules.value
            .filter { it.matches(requestMethod = method, requestUrl = url, multipartParts = multipartParts) }
            .maxByOrNull { it.multipartSpecificity }

    override fun clear() {
        _rules.value = emptyList()
    }
}
