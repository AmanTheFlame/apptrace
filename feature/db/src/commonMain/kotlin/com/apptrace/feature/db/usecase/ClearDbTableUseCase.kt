package com.apptrace.feature.db.usecase

import com.apptrace.feature.db.repository.LocalDbRepository

/** Abstraction for clearing all rows from a named local DB table. */
interface ClearDbTableUseCase {
    operator fun invoke(tableName: String)
}

class ClearDbTableUseCaseImpl(
    private val localDbRepository: LocalDbRepository,
) : ClearDbTableUseCase {
    override fun invoke(tableName: String) {
        localDbRepository.clearTableRows(tableName)
    }
}
