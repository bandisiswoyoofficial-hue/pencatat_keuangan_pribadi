package com.example.pencatat_keuangan_pribadi

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class NotificationRuleStoreTest {
    private val first = NotificationRule("1", "com.example.first", "Masuk", "pemasukan")
    private val second = NotificationRule("2", "com.example.second", "Keluar", "pengeluaran")

    @Test
    fun updatesOnlySelectedRuleAndAllowsItsOwnKeyword() {
        val updated = first.copy(keyword = "masuk", direction = "pengeluaran")
        assertEquals(listOf(updated, second), NotificationRuleStore.updatedRules(listOf(first, second), updated))
    }

    @Test
    fun rejectsMissingAndDuplicateRules() {
        val rules = listOf(first, second)
        assertThrows(IllegalArgumentException::class.java) {
            NotificationRuleStore.updatedRules(rules, first.copy(id = "missing"))
        }
        assertThrows(IllegalArgumentException::class.java) {
            NotificationRuleStore.updatedRules(
                rules,
                first.copy(packageName = second.packageName, keyword = "KELUAR")
            )
        }
        assertEquals(listOf(first, second), rules)
    }
}
