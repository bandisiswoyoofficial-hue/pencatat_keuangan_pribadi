part of '../aplikasi_keuangan.dart';

extension _DetailTransaksiHarian on _HalamanUtamaState {
  void _bukaDetailTransaksiHarian(int id) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => ListenableBuilder(
          listenable: _versiData,
          builder: (context, _) {
            final item = _semuaData
                .where((data) => data['id'] == id)
                .firstOrNull;
            final isKas =
                item?['jenis'] == 'pemasukan' ||
                item?['jenis'] == 'pengeluaran';
            final arusTagihan = item?['is_arus_kas_hutang'] == 1;
            final jenis = item?['jenis']?.toString();
            final ikonHeader = switch (jenis) {
              'hutang' => _ikonJenisTagihan('hutang', ukuran: 24),
              'piutang' => _ikonJenisTagihan('piutang', ukuran: 24),
              _ => null,
            };
            final warnaHeader = switch (jenis) {
              'pemasukan' => _warnaPemasukan(context),
              'pengeluaran' => _warnaPengeluaran(context),
              'hutang' => _warnaHutang(context),
              'piutang' => _warnaPiutang(context),
              _ => _warnaUtamaDashboard(context),
            };
            final sedangMenghapus = _menghapusTransaksiHarian.contains(id);
            return Scaffold(
              key: ValueKey('detail-transaksi-$id'),
              appBar: AppBar(
                automaticallyImplyLeading: false,
                backgroundColor: warnaHeader,
                foregroundColor: Colors.white,
                title: judulAppBarBerikon(
                  Icons.receipt_long_outlined,
                  const Text.label('Detail Transaksi'),
                  ikonKustom: ikonHeader,
                ),
                actions: [
                  if (item != null &&
                      isKas &&
                      !arusTagihan &&
                      transaksiDapatDiubah(item))
                    IconButton(
                      key: ValueKey('edit-transaksi-$id'),
                      tooltip: teksLokal(context, 'Ubah transaksi'),
                      onPressed: sedangMenghapus
                          ? null
                          : () => _tampilkanFormUbah(item),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  if (item != null && isKas && !arusTagihan)
                    IconButton(
                      key: ValueKey('hapus-transaksi-$id'),
                      tooltip: teksLokal(context, 'Hapus transaksi'),
                      onPressed: sedangMenghapus
                          ? null
                          : () => _hapusTransaksiHarian(context, id),
                      icon: const Icon(Icons.delete_outline),
                    ),
                ],
              ),
              body: item == null
                  ? const Center(
                      child: Text.label('Transaksi tidak ditemukan.'),
                    )
                  : _buildIsiDetailTransaksi(context, item),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIsiDetailTransaksi(
    BuildContext context,
    Map<String, dynamic> item,
  ) {
    final jenis = item['jenis']?.toString() ?? '';
    final isKas = jenis == 'pemasukan' || jenis == 'pengeluaran';
    final isPositif = jenis == 'pemasukan' || jenis == 'piutang';
    final warna = switch (jenis) {
      'pemasukan' => _warnaPemasukan(context),
      'pengeluaran' => _warnaPengeluaran(context),
      'hutang' => _warnaHutang(context),
      'piutang' => _warnaPiutang(context),
      _ => _warnaUtamaDashboard(context),
    };
    final gelap = Theme.of(context).brightness == Brightness.dark;
    final warnaLatar = gelap
        ? switch (jenis) {
            'pemasukan' => Colors.green.shade900,
            'pengeluaran' => Colors.deepOrange.shade900,
            'hutang' => Colors.orange.shade900,
            'piutang' => Colors.teal.shade900,
            _ => Colors.blueGrey.shade900,
          }
        : switch (jenis) {
            'pemasukan' => Colors.green.shade50,
            'pengeluaran' => Colors.orange.shade50,
            'hutang' => Colors.orange.shade50,
            'piutang' => Colors.teal.shade50,
            _ => Colors.blueGrey.shade50,
          };
    final kategori = item['kategori']?.toString().trim() ?? '';
    final namaRekening = _rekening
        .where((rekening) => rekening['id'] == item['rekening_id'])
        .map((rekening) => rekening['nama'].toString())
        .firstOrNull;
    final tanggalMentah = item['tanggal']?.toString() ?? '';
    final tanggal = _parseTanggal(tanggalMentah);
    final memilikiWaktu = RegExp(r'[T ]\d{2}:\d{2}').hasMatch(tanggalMentah);
    final tanggalLokal = memilikiWaktu ? tanggal?.toLocal() : tanggal;
    final locale = Localizations.localeOf(context).languageCode;
    final tanggalTampil = tanggalLokal == null
        ? tanggalMentah
        : DateFormat(
            memilikiWaktu ? 'd MMMM y · HH:mm' : 'd MMMM y',
            locale,
          ).format(tanggalLokal);
    final labelJenis = switch (jenis) {
      'pemasukan' => 'Pemasukan',
      'pengeluaran' => 'Pengeluaran',
      'hutang' => 'Hutang',
      'piutang' => 'Piutang',
      _ => jenis,
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (item['is_arus_kas_hutang'] == 1)
            const Text.label(
              'Ubah atau hapus arus kas ini melalui tagihan atau pembayarannya.',
            ),
          const SizedBox(height: 8),
          Center(
            child: CircleAvatar(
              radius: 30,
              backgroundColor: warnaLatar,
              child: jenis == 'hutang' || jenis == 'piutang'
                  ? _ikonJenisTagihan(jenis, ukuran: 28)
                  : Icon(_ikonKategoriTransaksi(item), color: warna, size: 28),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            teksLokal(context, labelJenis).toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: warna,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${isPositif ? '+' : '-'} ${_formatRupiah.format(item['nominal'])}',
            key: const Key('nominal-detail-transaksi'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: warna,
              fontWeight: FontWeight.bold,
              fontSize: 26,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tanggalTampil,
            key: const Key('tanggal-detail-transaksi'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  if (isKas)
                    _barisDetailTransaksi(
                      context,
                      Icons.account_balance_wallet_outlined,
                      Colors.teal,
                      'Rekening',
                      namaRekening ?? 'Tidak diketahui',
                    )
                  else
                    _barisDetailTransaksi(
                      context,
                      Icons.person_outline,
                      Colors.purple,
                      'Nama Orang',
                      item['nama_orang']?.toString() ?? 'Tidak diketahui',
                    ),
                  const Divider(height: 1),
                  _barisDetailTransaksi(
                    context,
                    Icons.description_outlined,
                    Colors.deepOrange,
                    'Judul',
                    item['judul']?.toString() ?? '',
                  ),
                  if (isKas) ...[
                    const Divider(height: 1),
                    _barisDetailTransaksi(
                      context,
                      Icons.sell_outlined,
                      Colors.teal,
                      'Kategori',
                      kategori.isEmpty
                          ? 'Tanpa kategori'
                          : item['is_arus_kas_hutang'] == 1 &&
                                [
                                  'Hutang',
                                  'Piutang',
                                  'Hutang/Piutang',
                                ].contains(kategori)
                          ? teksLokal(context, kategori)
                          : kategori,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (!isKas) ...[
            const SizedBox(height: 12),
            const Text.label(
              'Untuk mengelola hutang atau piutang, buka tab Hutang.',
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _barisDetailTransaksi(
    BuildContext context,
    IconData ikon,
    MaterialColor warna,
    String label,
    String nilai,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(ikon, color: _warnaIkon(context, warna)),
          const SizedBox(width: 12),
          Text.label(label, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              nilai,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _hapusTransaksiHarian(BuildContext halaman, int id) async {
    if (_menghapusTransaksiHarian.contains(id)) return;
    _perbaruiTampilan(() => _menghapusTransaksiHarian.add(id));
    var dihapus = false;
    try {
      final konfirmasi = await showDialog<bool>(
        context: halaman,
        builder: (context) => AlertDialog(
          title: const Text.label('Hapus transaksi?'),
          content: const Text.label('Transaksi ini akan dihapus permanen.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text.label('Batal'),
            ),
            TextButton(
              key: const Key('konfirmasi-hapus-transaksi'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text.label('Hapus'),
            ),
          ],
        ),
      );
      if (konfirmasi != true || !mounted || !halaman.mounted) return;

      final hapus = widget.hapusTransaksi ?? _dbHelper.hapusTransaksi;
      if (await hapus(id) != 1) {
        throw StateError('Transaksi tidak ditemukan.');
      }
      dihapus = true;
      _riwayatCicilan.remove(id);
      await _muatDataSetelahPerubahan();
      if (halaman.mounted && ModalRoute.of(halaman)?.isCurrent == true) {
        Navigator.of(halaman).pop();
      }
    } on StateError catch (error) {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Transaksi dihapus, tetapi data gagal diperbarui.'
              : error.message.toString(),
        );
      }
    } on DatabaseException {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Transaksi dihapus, tetapi data gagal diperbarui.'
              : 'Transaksi gagal dihapus. Coba lagi.',
        );
      }
    } finally {
      if (mounted) {
        _perbaruiTampilan(() => _menghapusTransaksiHarian.remove(id));
      }
    }
  }
}
