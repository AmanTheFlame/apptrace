package com.apptrace.feature.db.repository

import com.apptrace.core.model.DbStoreType
import com.apptrace.core.model.DbTable
import com.apptrace.core.model.DbTablePage

/** Abstraction for discovering local databases & preference stores. */
interface LocalDbScanner {
    fun scanAll(): List<DbTable>

    fun readPage(
        tableName: String,
        type: DbStoreType,
        offset: Int,
        limit: Int,
    ): DbTablePage? = null
}
