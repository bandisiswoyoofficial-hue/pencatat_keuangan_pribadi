package com.example.pencatat_keuangan_pribadi

import android.app.Notification
import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteException
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import java.security.MessageDigest
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import org.json.JSONArray
import org.json.JSONObject
import org.json.JSONException

class NotificationTransactionListener : NotificationListenerService() {
    override fun onNotificationPosted(notification: StatusBarNotification) {
        if (!isEnabled(this) || notification.packageName == packageName) return

        val extras = notification.notification.extras ?: return
        val applicationName = try {
            packageManager.getApplicationLabel(
                packageManager.getApplicationInfo(notification.packageName, 0)
            ).toString()
        } catch (_: android.content.pm.PackageManager.NameNotFoundException) {
            notification.packageName
        }
        val message = buildString {
            append(extras.getCharSequence(Notification.EXTRA_TITLE) ?: "")
            append(' ')
            append(extras.getCharSequence(Notification.EXTRA_TEXT) ?: "")
            append(' ')
            append(extras.getCharSequence(Notification.EXTRA_BIG_TEXT) ?: "")
            extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)?.forEach {
                append(' ')
                append(it)
            }
        }
        val rules = try {
            NotificationRuleStore.load(this)
        } catch (_: JSONException) {
            Log.e("NotificationTransaction", "Data aturan notifikasi tidak valid.")
            return
        } catch (_: IllegalArgumentException) {
            Log.e("NotificationTransaction", "Data aturan notifikasi tidak valid.")
            return
        } catch (_: IllegalStateException) {
            Log.e("NotificationTransaction", "Data aturan notifikasi tidak dapat dibaca.")
            return
        } catch (_: ClassCastException) {
            Log.e("NotificationTransaction", "Data aturan notifikasi tidak valid.")
            return
        } catch (_: SecurityException) {
            Log.e("NotificationTransaction", "Akses aturan notifikasi ditolak.")
            return
        }
        val (jenis, nominal) = NotificationTransactionParser.parse(
            notification.packageName,
            applicationName,
            message,
            rules
        ) ?: return
        val tanggal = SimpleDateFormat("yyyy-MM-dd", Locale.ROOT)
            .format(Date(notification.postTime))
        val id = createNotificationId(
            notification.packageName,
            notification.key,
            notification.postTime,
            jenis,
            nominal
        )

        val transaction = JSONObject()
            .put("id", id)
            .put("nominal", nominal)
            .put("jenis", jenis)
            .put("aplikasi", applicationName.take(50))
            .put("tanggal", tanggal)
        if (!saveToDatabase(this, transaction)) {
            enqueueTransaction(this, transaction)
        }
        MainActivity.kirimNotifikasiTransaksiBaru()
    }

    private fun createNotificationId(
        packageName: String,
        key: String,
        postTime: Long,
        jenis: String,
        nominal: Long
    ): String {
        val source = "$packageName|$key|$postTime|$jenis|$nominal"
        return MessageDigest.getInstance("SHA-256")
            .digest(source.toByteArray())
            .joinToString("") { "%02x".format(it) }
    }

    companion object {
        private const val PREFERENCES = "notification_transaction_import"
        private const val ENABLED = "enabled"
        private const val PENDING = "pending"
        private const val MAX_PENDING = 200

        private fun saveToDatabase(context: Context, transaction: JSONObject): Boolean {
            val databaseFile = context.getDatabasePath("keuangan_pribadi.db")
            if (!databaseFile.exists()) return false

            var database: SQLiteDatabase? = null
            return try {
                database = SQLiteDatabase.openDatabase(
                    databaseFile.absolutePath,
                    null,
                    SQLiteDatabase.OPEN_READWRITE
                )
                if (!tableExists(database, "transaksi") ||
                    !tableExists(database, "rekening") ||
                    !tableExists(database, "sumber_notifikasi")
                ) {
                    return false
                }

                database.beginTransaction()
                try {
                    val notificationId = transaction.getString("id")
                    val alreadyImported = database.query(
                        "sumber_notifikasi",
                        arrayOf("notification_id"),
                        "notification_id = ?",
                        arrayOf(notificationId),
                        null,
                        null,
                        null,
                        "1"
                    ).use { it.moveToFirst() }
                    if (alreadyImported) {
                        database.setTransactionSuccessful()
                        return true
                    }

                    val accountId = database.rawQuery(
                        "SELECT id FROM rekening ORDER BY id ASC LIMIT 1",
                        null
                    ).use { cursor ->
                        if (cursor.moveToFirst()) cursor.getLong(0) else null
                    } ?: return false

                    val transactionValues = ContentValues().apply {
                        put("judul", "Transaksi ${transaction.getString("aplikasi")}")
                        put("nominal", transaction.getLong("nominal"))
                        put("jenis", transaction.getString("jenis"))
                        put("rekening_id", accountId)
                        put("kategori", "Lainnya")
                        put("kategori_ikon", "category")
                        put("tanggal", transaction.getString("tanggal"))
                        put("dibuat_pada", utcTimestamp())
                        put("lunas", 0)
                    }
                    database.insertOrThrow("transaksi", null, transactionValues)
                    database.insertOrThrow(
                        "sumber_notifikasi",
                        null,
                        ContentValues().apply {
                            put("notification_id", notificationId)
                        }
                    )
                    database.setTransactionSuccessful()
                    true
                } finally {
                    database.endTransaction()
                }
            } catch (_: SQLiteException) {
                false
            } finally {
                database?.close()
            }
        }

        private fun tableExists(database: SQLiteDatabase, table: String): Boolean =
            database.rawQuery(
                "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
                arrayOf(table)
            ).use { it.moveToFirst() }

        private fun utcTimestamp(): String =
            SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.ROOT).apply {
                timeZone = java.util.TimeZone.getTimeZone("UTC")
            }.format(Date())

        fun isEnabled(context: Context): Boolean =
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .getBoolean(ENABLED, false)

        fun setEnabled(context: Context, enabled: Boolean) {
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(ENABLED, enabled)
                .apply()
        }

        fun pendingTransactions(context: Context): List<Map<String, Any>> {
            val stored = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .getString(PENDING, "[]") ?: "[]"
            val pending = JSONArray(stored)
            return (0 until pending.length()).map { index ->
                val item = pending.getJSONObject(index)
                mapOf(
                    "id" to item.getString("id"),
                    "nominal" to item.getLong("nominal"),
                    "jenis" to item.getString("jenis"),
                    "aplikasi" to item.getString("aplikasi"),
                    "tanggal" to item.getString("tanggal")
                )
            }
        }

        fun acknowledge(context: Context, ids: List<String>) {
            val acknowledged = ids.toSet()
            val oldItems = JSONArray(
                context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                    .getString(PENDING, "[]") ?: "[]"
            )
            val remaining = JSONArray()
            for (index in 0 until oldItems.length()) {
                val item = oldItems.getJSONObject(index)
                if (!acknowledged.contains(item.optString("id"))) {
                    remaining.put(item)
                }
            }
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .edit()
                .putString(PENDING, remaining.toString())
                .apply()
        }

        private fun enqueueTransaction(context: Context, transaction: JSONObject) {
            val preferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            val oldItems = JSONArray(preferences.getString(PENDING, "[]") ?: "[]")
            val id = transaction.getString("id")
            for (index in 0 until oldItems.length()) {
                if (oldItems.getJSONObject(index).optString("id") == id) return
            }

            oldItems.put(transaction)
            val first = (oldItems.length() - MAX_PENDING).coerceAtLeast(0)
            val bounded = JSONArray()
            for (index in first until oldItems.length()) {
                bounded.put(oldItems.getJSONObject(index))
            }
            preferences.edit().putString(PENDING, bounded.toString()).apply()
        }
    }
}
