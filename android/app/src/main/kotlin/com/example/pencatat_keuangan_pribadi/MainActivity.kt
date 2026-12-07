package com.example.pencatat_keuangan_pribadi

import android.content.ComponentName
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONException

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.example.pencatat_keuangan_pribadi/notifikasi"
        var channel: MethodChannel? = null
            private set

        fun kirimNotifikasiTransaksiBaru() {
            Handler(Looper.getMainLooper()).post {
                channel?.invokeMethod("notifikasiTransaksiBaru", null)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "memilikiAksesNotifikasi" -> result.success(memilikiAksesNotifikasi())
                "imporNotifikasiAktif" -> result.success(
                    NotificationTransactionListener.isEnabled(this)
                )
                "aturImporNotifikasi" -> {
                    val aktif = call.argument<Boolean>("aktif")
                    if (aktif == null) {
                        result.error("ARGUMEN_TIDAK_VALID", "Status fitur tidak valid.", null)
                    } else {
                        NotificationTransactionListener.setEnabled(this, aktif)
                        result.success(null)
                    }
                }
                "bukaPengaturanAksesNotifikasi" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    result.success(null)
                }
                "bukaInfoAplikasi" -> {
                    startActivity(
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                            .setData(android.net.Uri.fromParts("package", packageName, null))
                    )
                    result.success(null)
                }
                "ambilAplikasiTerpasang" -> {
                    try {
                        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
                        val aplikasi = packageManager.queryIntentActivities(intent, 0)
                            .distinctBy { it.activityInfo.packageName }
                            .filter { it.activityInfo.packageName != packageName }
                            .map {
                                val nama = it.loadLabel(packageManager).toString()
                                val packageName = it.activityInfo.packageName
                                mapOf(
                                    "nama" to nama,
                                    "packageName" to packageName,
                                    "keuangan" to NotificationTransactionParser.isPaymentApplication(
                                        packageName, nama
                                    )
                                )
                            }
                        result.success(aplikasi)
                    } catch (_: SecurityException) {
                        result.error("APLIKASI_GAGAL", "Daftar aplikasi tidak dapat diakses.", null)
                    }
                }
                "ambilAturanNotifikasi" -> prosesAturan(result) {
                    NotificationRuleStore.load(this)
                }
                "tambahAturanNotifikasi" -> {
                    val args = call.arguments as? Map<*, *>
                    val packageName = args?.get("packageName") as? String
                    val keyword = args?.get("keyword") as? String
                    val direction = args?.get("direction") as? String
                    if (packageName == null || keyword == null || direction == null) {
                        result.error("ARGUMEN_TIDAK_VALID", "Data aturan tidak valid.", null)
                    } else {
                        prosesAturan(result) {
                            NotificationRuleStore.add(this, packageName, keyword, direction)
                            NotificationRuleStore.load(this)
                        }
                    }
                }
                "ubahAturanNotifikasi" -> {
                    val args = call.arguments as? Map<*, *>
                    val id = args?.get("id") as? String
                    val packageName = args?.get("packageName") as? String
                    val keyword = args?.get("keyword") as? String
                    val direction = args?.get("direction") as? String
                    if (id == null || packageName == null || keyword == null || direction == null) {
                        result.error("ARGUMEN_TIDAK_VALID", "Data aturan tidak valid.", null)
                    } else {
                        prosesAturan(result) {
                            NotificationRuleStore.update(this, id, packageName, keyword, direction)
                            NotificationRuleStore.load(this)
                        }
                    }
                }
                "hapusAturanNotifikasi" -> {
                    val args = call.arguments as? Map<*, *>
                    val id = args?.get("id") as? String
                    if (id == null) {
                        result.error("ARGUMEN_TIDAK_VALID", "ID aturan tidak valid.", null)
                    } else {
                        prosesAturan(result) {
                            NotificationRuleStore.remove(this, id)
                            NotificationRuleStore.load(this)
                        }
                    }
                }
                "ambilNotifikasiTransaksi" -> result.success(
                    NotificationTransactionListener.pendingTransactions(this)
                )
                "konfirmasiNotifikasiTransaksi" -> {
                    val ids = call.argument<List<String>>("ids")
                    if (ids == null) {
                        result.error("ARGUMEN_TIDAK_VALID", "Daftar notifikasi tidak valid.", null)
                    } else {
                        NotificationTransactionListener.acknowledge(this, ids)
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun prosesAturan(
        result: MethodChannel.Result,
        action: () -> List<NotificationRule>
    ) {
        try {
            result.success(action().map { it.toMap() })
        } catch (error: IllegalArgumentException) {
            result.error("ATURAN_TIDAK_VALID", error.message, null)
        } catch (_: JSONException) {
            result.error("ATURAN_GAGAL", "Data aturan notifikasi tidak valid.", null)
        } catch (_: IllegalStateException) {
            result.error("ATURAN_GAGAL", "Aturan notifikasi tidak dapat disimpan atau dibaca.", null)
        } catch (_: ClassCastException) {
            result.error("ATURAN_GAGAL", "Data aturan notifikasi tidak valid.", null)
        } catch (_: SecurityException) {
            result.error("ATURAN_GAGAL", "Akses aturan notifikasi ditolak.", null)
        }
    }

    private fun memilikiAksesNotifikasi(): Boolean {
        val komponen = ComponentName(this, NotificationTransactionListener::class.java)
            .flattenToString()
        val listenersAktif = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners"
        ) ?: return false
        return listenersAktif.split(':').any { it.equals(komponen, ignoreCase = true) }
    }
}
