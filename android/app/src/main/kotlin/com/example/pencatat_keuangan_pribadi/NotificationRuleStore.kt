package com.example.pencatat_keuangan_pribadi

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

internal data class NotificationRule(
    val id: String,
    val packageName: String,
    val keyword: String,
    val direction: String
) {
    init {
        require(id.isNotBlank()) { "ID aturan tidak valid." }
        require(PACKAGE_PATTERN.matches(packageName)) { "Nama package tidak valid." }
        require(keyword.isNotBlank() && keyword.length <= 200) { "Kata kunci tidak valid." }
        require(direction == "pemasukan" || direction == "pengeluaran") {
            "Jenis transaksi tidak valid."
        }
    }

    fun toMap(): Map<String, String> = mapOf(
        "id" to id,
        "packageName" to packageName,
        "keyword" to keyword,
        "direction" to direction
    )

    companion object {
        private val PACKAGE_PATTERN = Regex(
            """[a-zA-Z][a-zA-Z0-9_]*(?:\.[a-zA-Z][a-zA-Z0-9_]*)+"""
        )
    }
}

internal object NotificationRuleStore {
    private const val PREFERENCES = "notification_matching_rules"
    private const val RULES = "rules"

    fun load(context: Context): List<NotificationRule> {
        val stored = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .getString(RULES, "[]") ?: throw IllegalStateException("Data aturan tidak valid.")
        val rules = JSONArray(stored)
        return (0 until rules.length()).map { index ->
            val item = rules.getJSONObject(index)
            NotificationRule(
                item.getString("id"),
                item.getString("packageName"),
                item.getString("keyword"),
                item.getString("direction")
            )
        }
    }

    fun add(context: Context, packageName: String, keyword: String, direction: String) {
        val rule = NotificationRule(
            UUID.randomUUID().toString(),
            packageName.trim(),
            keyword.trim(),
            direction
        )
        val rules = load(context)
        validateUnique(rules, rule)
        save(context, rules + rule)
    }

    fun update(context: Context, id: String, packageName: String, keyword: String, direction: String) {
        val rule = NotificationRule(id, packageName.trim(), keyword.trim(), direction)
        save(context, updatedRules(load(context), rule))
    }

    internal fun updatedRules(rules: List<NotificationRule>, rule: NotificationRule): List<NotificationRule> {
        require(rules.any { it.id == rule.id }) { "Aturan tidak ditemukan." }
        validateUnique(rules, rule)
        return rules.map { if (it.id == rule.id) rule else it }
    }

    private fun validateUnique(rules: List<NotificationRule>, rule: NotificationRule) {
        require(rules.none {
            it.id != rule.id && it.packageName == rule.packageName &&
                it.keyword.equals(rule.keyword, ignoreCase = true)
        }) { "Aturan untuk package dan kata kunci ini sudah ada." }
    }

    fun remove(context: Context, id: String) {
        val rules = load(context)
        require(rules.any { it.id == id }) { "Aturan tidak ditemukan." }
        save(context, rules.filterNot { it.id == id })
    }

    private fun save(context: Context, rules: List<NotificationRule>) {
        val data = JSONArray()
        rules.forEach { rule -> data.put(JSONObject(rule.toMap())) }
        val saved = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .edit()
            .putString(RULES, data.toString())
            .commit()
        check(saved) { "Aturan notifikasi gagal disimpan." }
    }
}
