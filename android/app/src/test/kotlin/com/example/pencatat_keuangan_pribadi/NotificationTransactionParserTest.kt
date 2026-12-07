package com.example.pencatat_keuangan_pribadi

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class NotificationTransactionParserTest {
    @Test
    fun recognizesGopayTransferAndBrimoIncoming() {
        assertEquals(
            "pengeluaran" to 100000L,
            NotificationTransactionParser.parse(
                "com.gojek.gopay",
                "GoPay",
                "Tranfer Berhasil RP 100.000 udah di kirim ke BRI Pengguna"
            )
        )
        assertEquals(
            "pemasukan" to 100000L,
            NotificationTransactionParser.parse(
                "id.co.bri.brimo",
                "BRImo",
                "Sobat BRI! Dana Rp 100.000 Masuk ke rekening " +
                    "Dana Rp 100.000 Masuk ke rekening"
            )
        )
    }

    @Test
    fun keepsExistingPatternsAndHandlesZeroDecimalRupiah() {
        assertEquals(
            "pengeluaran" to 12500L,
            NotificationTransactionParser.parse(
                "com.gojek.gopay",
                "GoPay",
                "Pembayaran berhasil Rp 12.500,00."
            )
        )
        assertEquals(
            "pemasukan" to 20000L,
            NotificationTransactionParser.parse(
                "id.co.bri.brimo",
                "BRImo",
                "Uang masuk IDR 20000"
            )
        )
    }

    @Test
    fun ignoresAmbiguousDirectionsAndAmounts() {
        assertNull(
            NotificationTransactionParser.parse(
                "com.gojek.gopay",
                "GoPay",
                "Transfer Berhasil Rp 100.000 udah di kirim ke BRI. Saldo Rp 500.000"
            )
        )
        assertNull(
            NotificationTransactionParser.parse(
                "id.co.bri.brimo",
                "BRImo",
                "Dana Rp 100.000,50 masuk ke rekening"
            )
        )
        assertNull(
            NotificationTransactionParser.parse(
                "com.gojek.gopay",
                "GoPay",
                "Transfer Berhasil Rp 100.000"
            )
        )
        assertNull(
            NotificationTransactionParser.parse(
                "id.co.bri.brimo",
                "BRImo",
                "Pembayaran diterima Rp 100.000"
            )
        )
        assertNull(
            NotificationTransactionParser.parse(
                "com.example.other",
                "Aplikasi lain",
                "Dana Rp 100.000 masuk ke rekening"
            )
        )
    }

    @Test
    fun customRulesMatchExactPackageAndKeywordIgnoringCase() {
        val rule = NotificationRule(
            "1", "com.example.wallet", "Transfer selesai", "pengeluaran"
        )
        assertEquals(
            "pengeluaran" to 25000L,
            NotificationTransactionParser.parse(
                "com.example.wallet",
                "Dompet",
                "TRANSFER SELESAI Rp 25.000",
                listOf(rule)
            )
        )
        assertNull(
            NotificationTransactionParser.parse(
                "com.example.other",
                "Lainnya",
                "TRANSFER SELESAI Rp 25.000",
                listOf(rule)
            )
        )
        assertNull(
            NotificationTransactionParser.parse(
                "com.example.wallet",
                "Dompet",
                "TRANSFER SELESAI tanpa nominal",
                listOf(rule)
            )
        )
    }

    @Test
    fun customRulesOverrideDefaultsAndConflictsAreIgnored() {
        val custom = NotificationRule(
            "1", "id.co.bri.brimo", "masuk ke rekening", "pengeluaran"
        )
        val message = "Dana Rp 100.000 masuk ke rekening"
        assertEquals(
            "pengeluaran" to 100000L,
            NotificationTransactionParser.parse(
                "id.co.bri.brimo", "BRImo", message, listOf(custom)
            )
        )
        val conflicting = NotificationRule(
            "2", "id.co.bri.brimo", "dana", "pemasukan"
        )
        assertNull(
            NotificationTransactionParser.parse(
                "id.co.bri.brimo", "BRImo", message, listOf(custom, conflicting)
            )
        )
        assertEquals(
            "pemasukan" to 100000L,
            NotificationTransactionParser.parse(
                "id.co.bri.brimo",
                "BRImo",
                message,
                listOf(NotificationRule("3", "id.co.bri.brimo", "tidak cocok", "pengeluaran"))
            )
        )
    }
}
