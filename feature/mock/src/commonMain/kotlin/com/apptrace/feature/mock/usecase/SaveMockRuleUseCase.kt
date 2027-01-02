package com.apptrace.feature.mock.usecase

import com.apptrace.core.model.MockRule
import com.apptrace.feature.mock.repository.MockRuleRepository

/** Abstraction for creating or updating a [MockRule]. */
interface SaveMockRuleUseCase {
    operator fun invoke(rule: MockRule)
}

class SaveMockRuleUseCaseImpl(
    private val mockRuleRepository: MockRuleRepository,
) : SaveMockRuleUseCase {
    override fun invoke(rule: MockRule) {
        mockRuleRepository.add(rule)
    }
}
