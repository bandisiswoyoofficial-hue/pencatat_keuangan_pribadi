part of '../aplikasi_keuangan.dart';

extension _PembayaranTagihan on _HalamanUtamaState {
  int _hitungTotal(String jenis) {
    if (jenis == 'hutang' || jenis == 'piutang') {
      final kelompok = <(String, int), List<Map<String, dynamic>>>{};
      for (final item in _transaksiTagihan.where(
        (item) => item['jenis'] == jenis,
      )) {
        final kunci = (
          _kunciNamaTagihan(item['nama_orang']?.toString() ?? ''),
          item['siklus_tagihan'] as int? ?? 0,
        );
        kelompok.putIfAbsent(kunci, () => []).add(item);
      }
      return kelompok.values.fold<int>(
        0,
        (total, items) => total + _saldoKelompok(items).$1,
      );
    }
    return _semuaData
        .where((item) => item['jenis'] == jenis)
        .fold<int>(0, (total, item) => total + (item['nominal'] as int));
  }

  Future<List<Map<String, dynamic>>> _ambilRiwayatCicilan(int id) {
    return _riwayatCicilan.putIfAbsent(
      id,
      () => widget.muatAngsuran != null || widget.muatTransaksi != null
          ? Future.value(
              _semuaAngsuran
                  .where((item) => item['transaksi_id'] == id)
                  .toList()
                ..sort((a, b) {
                  final tanggal = b['tanggal'].toString().compareTo(
                    a['tanggal'].toString(),
                  );
                  return tanggal != 0
                      ? tanggal
                      : (b['id'] as int).compareTo(a['id'] as int);
                }),
            )
          : Future.sync(() => _dbHelper.ambilAngsuran(id)),
    );
  }

  Future<void> _perbaruiSetelahCicilan(int transaksiId) async {
    _riwayatCicilan.remove(transaksiId);
    try {
      await _muatDataSetelahPerubahan();
    } on DatabaseException {
      _laporkanKesalahanNotifikasi(
        'Perubahan cicilan tersimpan, tetapi data gagal diperbarui.',
      );
    } on StateError {
      _laporkanKesalahanNotifikasi(
        'Perubahan cicilan tersimpan, tetapi data gagal diperbarui.',
      );
    } on ArgumentError {
      _laporkanKesalahanNotifikasi(
        'Perubahan cicilan tersimpan, tetapi data gagal diperbarui.',
      );
    } on PlatformException {
      _laporkanKesalahanNotifikasi(
        'Perubahan cicilan tersimpan, tetapi data gagal diperbarui.',
      );
    } on FormatException {
      _laporkanKesalahanNotifikasi(
        'Perubahan cicilan tersimpan, tetapi data gagal diperbarui.',
      );
    }
  }

  Future<void> _aturJadwalAngsuran({
    required int transaksiId,
    required int jadwalId,
    required bool sudahDibayar,
    required int pengaruhiSaldo,
    required int? rekeningId,
    required String? buktiPembayaran,
  }) async {
    final atur = widget.aturJadwalAngsuran;
    if (atur != null) {
      await atur(
        transaksiId: transaksiId,
        jadwalId: jadwalId,
        sudahDibayar: sudahDibayar,
        pengaruhiSaldo: pengaruhiSaldo,
        rekeningId: rekeningId,
        buktiPembayaran: buktiPembayaran,
      );
    } else {
      await _dbHelper.aturJadwalAngsuran(
        transaksiId: transaksiId,
        jadwalId: jadwalId,
        sudahDibayar: sudahDibayar,
        pengaruhiSaldo: pengaruhiSaldo,
        rekeningId: rekeningId,
        buktiPembayaran: buktiPembayaran,
      );
    }
    await _perbaruiSetelahCicilan(transaksiId);
  }

  Future<void> _ubahPembayaranAngsuran(
    int transaksiId,
    int angsuranId,
    int nominal,
    DateTime tanggal,
  ) async {
    final ubah = widget.ubahAngsuran ?? _dbHelper.ubahAngsuran;
    await ubah(
      transaksiId: transaksiId,
      angsuranId: angsuranId,
      nominal: nominal,
      tanggal: DateFormat('yyyy-MM-dd').format(tanggal),
    );
    await _perbaruiSetelahCicilan(transaksiId);
  }

  Future<void> _hapusPembayaranAngsuran(int transaksiId, int angsuranId) async {
    final hapus = widget.hapusAngsuran ?? _dbHelper.hapusAngsuran;
    await hapus(transaksiId: transaksiId, angsuranId: angsuranId);
    await _perbaruiSetelahCicilan(transaksiId);
  }

  Future<void> _tampilkanFormAngsuran(Map<String, dynamic> item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => ListenableBuilder(
          listenable: _versiData,
          builder: (context, _) {
            final id = item['id'];
            final terbaru = _semuaData
                .where((data) => data['id'] == id)
                .firstOrNull;
            if (terbaru == null ||
                (terbaru['jenis'] != 'hutang' &&
                    terbaru['jenis'] != 'piutang')) {
              return Scaffold(
                appBar: AppBar(
                  automaticallyImplyLeading: false,
                  title: judulAppBarBerikon(
                    Icons.receipt_long_outlined,
                    const Text.label('Detail Transaksi'),
                  ),
                ),
                body: const Center(
                  child: Text.label('Catatan hutang/piutang tidak ditemukan.'),
                ),
              );
            }
            return _HalamanDetailHutangPiutang(
              item: terbaru,
              rekening: _rekening,
              sisaTagihan: _sisaTagihan(terbaru),
              jadwal: _semuaJadwalAngsuran
                  .where((jadwal) => jadwal['transaksi_id'] == terbaru['id'])
                  .toList(),
              aturJadwal:
                  (
                    jadwalId,
                    sudahDibayar,
                    pengaruhiSaldo,
                    rekeningId,
                    buktiPembayaran,
                  ) => _aturJadwalAngsuran(
                    transaksiId: terbaru['id'] as int,
                    jadwalId: jadwalId,
                    sudahDibayar: sudahDibayar,
                    pengaruhiSaldo: pengaruhiSaldo,
                    rekeningId: rekeningId,
                    buktiPembayaran: buktiPembayaran,
                  ),
              ambilRiwayat: _ambilRiwayatCicilan,
              ubahPembayaran: (id, nominal, tanggal) => _ubahPembayaranAngsuran(
                terbaru['id'] as int,
                id,
                nominal,
                tanggal,
              ),
              hapusPembayaran: (id) =>
                  _hapusPembayaranAngsuran(terbaru['id'] as int, id),
            );
          },
        ),
      ),
    );
  }
}
