package com.example.pencatat_keuangan_pribadi

import java.util.Locale

internal object NotificationTransactionParser {
    private val amountPattern = Regex("""\b(?:rp\.?|idr)\s*([0-9][0-9.,]*)""")
    private val groupedAmount = Regex("""\d{1,3}(?:\.\d{3})+""")
    private val plainAmount = Regex("""\d+""")
    private val brimoIncoming = Regex(
        """\bdana\s+(?:rp\.?|idr)\s*[0-9][0-9.,]*\s+masuk\s+ke\s+rekening\b"""
    )
    private val gopaySuccess = Regex("""\b(?:transfer|tranfer)\s+berhasil\b""")
    private val gopaySent = Regex("""\b(?:sudah|udah|telah)\s+di\s*kirim\s+ke\b""")

    fun parse(
        packageName: String,
        applicationName: String,
        text: String,
        rules: List<NotificationRule> = emptyList()
    ): Pair<String, Long>? {
        val message = text.lowercase(Locale.ROOT)
        val matches = rules.filter {
            it.packageName == packageName &&
                message.contains(it.keyword.lowercase(Locale.ROOT))
        }
        val direction = if (matches.isNotEmpty()) {
            matches.map { it.direction }.distinct().singleOrNull() ?: return null
        } else {
            if (!isPaymentApplication(packageName, applicationName)) return null
            classifyDirection(packageName, message) ?: return null
        }
        val amount = parseAmount(message) ?: return null
        return direction to amount
    }

    internal fun isPaymentApplication(packageName: String, applicationName: String): Boolean {
        val source = "$packageName $applicationName".lowercase(Locale.ROOT)
        return listOf(
            "dana", "ovo", "gopay", "go pay", "shopeepay", "shopee pay",
            "linkaja", "bank", "bca", "bri", "bni", "mandiri", "jago",
            "seabank", "sea bank", "blu", "jenius", "cimb", "bsi", "btn",
            "permata", "neo", "flip", "isaku", "livin", "brimo", "mybca",
            "wondr", "doku", "sakuku"
        ).any(source::contains)
    }

    private fun classifyDirection(packageName: String, message: String): String? {
        val pemasukan = listOf(
            "uang masuk", "dana masuk", "saldo masuk", "saldo bertambah",
            "transfer masuk", "transfer dari", "menerima transfer", "menerima",
            "diterima", "top up", "top-up", "pengisian saldo", "cashback",
            "pengembalian dana", "refund", "kredit masuk"
        ).any(message::contains) ||
            (packageName.equals("id.co.bri.brimo", ignoreCase = true) &&
                brimoIncoming.containsMatchIn(message))
        val pengeluaran = listOf(
            "uang keluar", "dana keluar", "saldo berkurang", "pembayaran",
            "pembelian", "transfer ke", "mengirim", "berhasil dikirim",
            "berhasil membayar", "pembayaran berhasil", "pembelian berhasil",
            "transaksi debit", "transaksi debet", "debit", "transaksi berhasil di"
        ).any(message::contains) ||
            (packageName.equals("com.gojek.gopay", ignoreCase = true) &&
                gopaySuccess.containsMatchIn(message) &&
                gopaySent.containsMatchIn(message))
        if (pemasukan == pengeluaran) return null
        return if (pemasukan) "pemasukan" else "pengeluaran"
    }

    private fun parseAmount(message: String): Long? {
        val amounts = mutableSetOf<Long>()
        for (match in amountPattern.findAll(message)) {
            val value = match.groupValues[1].trimEnd('.', ',')
            val parts = value.split(',')
            if (parts.size > 2 || (parts.size == 2 && parts[1] != "00")) return null
            val whole = parts[0]
            if (!plainAmount.matches(whole) && !groupedAmount.matches(whole)) return null
            val amount = whole.replace(".", "").toLongOrNull() ?: return null
            if (amount <= 0) return null
            amounts.add(amount)
        }
        return amounts.singleOrNull()
    }
}
