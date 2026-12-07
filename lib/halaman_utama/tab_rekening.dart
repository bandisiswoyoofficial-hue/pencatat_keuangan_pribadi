part of '../aplikasi_keuangan.dart';

extension _TabRekening on _HalamanUtamaState {
  Widget _buildTabRekening() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const Key('tambah-rekening'),
                onPressed: _tampilkanFormRekening,
                icon: const Icon(Icons.add),
                label: const Text.label('Rekening'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('buka-transfer'),
                onPressed: _tampilkanFormTransfer,
                icon: Icon(
                  Icons.swap_horiz,
                  color: _warnaIkon(context, Colors.blue),
                ),
                label: const Text.label('Pindah saldo'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          key: const Key('total-saldo-rekening'),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.teal.shade700,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text.label(
                  'Total Saldo',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                _formatRupiah.format(
                  _rekening.fold<int>(
                    0,
                    (total, rekening) =>
                        total + (rekening['saldo'] as int? ?? 0),
                  ),
                ),
                key: const Key('nilai-total-saldo-rekening'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        for (final rekening in _rekening)
          Card(
            margin: const EdgeInsets.symmetric(vertical: 2),
            child: ListTile(
              key: ValueKey('rekening-${rekening['id']}'),
              onTap: () => _pilihAksiRekening(rekening),
              dense: true,
              visualDensity: const VisualDensity(vertical: -2),
              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
              minVerticalPadding: 4,
              leading: CircleAvatar(
                radius: 18,
                backgroundColor: _warnaUtamaDashboard(context),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              title: Text(rekening['nama'].toString()),
              subtitle: Text(
                'Saldo: ${_formatRupiah.format(rekening['saldo'] as int? ?? 0)}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right, size: 20),
            ),
          ),
        if (_rekening.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text.label('Belum ada rekening. Tambahkan rekening.'),
            ),
          ),
        if (_semuaTransfer.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(top: 10, bottom: 4),
            child: Text.label(
              'Riwayat pemindahan saldo',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
          for (final transfer in _semuaTransfer)
            ListTile(
              dense: true,
              visualDensity: const VisualDensity(vertical: -2),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              minVerticalPadding: 4,
              leading: Icon(
                Icons.swap_horiz,
                color: _warnaIkon(context, Colors.blue),
              ),
              title: Text(
                '${transfer['rekening_asal']} → ${transfer['rekening_tujuan']}',
              ),
              subtitle: Text(
                '${transfer['keterangan']} • ${_formatTanggal(transfer['tanggal'])}',
              ),
              trailing: Text(
                _formatRupiah.format(transfer['nominal']),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _pilihAksiRekening(Map<String, dynamic> rekening) async {
    final aksi = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(rekening['nama'].toString())),
            ListTile(
              key: const Key('aksi-saldo-awal-rekening'),
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: const Text.label('Ubah saldo awal'),
              onTap: () => Navigator.pop(context, 'saldo'),
            ),
            ListTile(
              key: const Key('aksi-ubah-nama-rekening'),
              leading: const Icon(Icons.edit_outlined),
              title: const Text.label('Ubah nama rekening'),
              onTap: () => Navigator.pop(context, 'nama'),
            ),
            ListTile(
              key: const Key('aksi-hapus-rekening'),
              leading: const Icon(Icons.delete_outline),
              title: const Text.label('Hapus rekening'),
              onTap: () => Navigator.pop(context, 'hapus'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (aksi) {
      case 'saldo':
        await _tampilkanFormSaldoAwal(rekening);
      case 'nama':
        await _tampilkanFormUbahNamaRekening(rekening);
      case 'hapus':
        await _konfirmasiHapusRekening(rekening);
    }
  }
}
