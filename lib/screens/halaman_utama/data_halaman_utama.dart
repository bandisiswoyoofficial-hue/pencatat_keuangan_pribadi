part of '../aplikasi_keuangan.dart';

extension _DataHalamanUtama on _HalamanUtamaState {
  List<Map<String, dynamic>> get _transaksiHarian => _semuaData
      .where(
        (item) =>
            item['jenis'] == 'pemasukan' || item['jenis'] == 'pengeluaran',
      )
      .toList();

  List<Map<String, dynamic>> get _transaksiTagihan => _semuaData
      .where((item) => item['jenis'] == 'hutang' || item['jenis'] == 'piutang')
      .toList();

  Future<void> _muatData() async {
    final generasi = ++_generasiMuatData;
    if (widget.muatTransaksi == null) {
      try {
        await _imporNotifikasiTertunda();
      } on PlatformException {
        _laporkanKesalahanNotifikasi(
          'Antrean notifikasi transaksi gagal dibaca.',
        );
      } on DatabaseException {
        _laporkanKesalahanNotifikasi(
          'Transaksi dari notifikasi gagal disimpan.',
        );
      } on ArgumentError {
        _laporkanKesalahanNotifikasi(
          'Data transaksi dari notifikasi tidak valid.',
        );
      } on StateError catch (error) {
        _laporkanKesalahanNotifikasi(error.message.toString());
      } on FormatException {
        _laporkanKesalahanNotifikasi(
          'Format transaksi dari notifikasi tidak valid.',
        );
      }
    }
    final muatTransaksi = widget.muatTransaksi;
    final data = muatTransaksi != null
        ? await muatTransaksi()
        : await _dbHelper.ambilSemuaTransaksi();
    final muatAngsuran = widget.muatAngsuran;
    final angsuran = muatAngsuran != null
        ? await muatAngsuran()
        : muatTransaksi == null
        ? await _dbHelper.ambilSemuaAngsuran()
        : <Map<String, dynamic>>[];
    final muatPembayaranKelompok = widget.muatPembayaranKelompok;
    final pembayaranKelompok = muatPembayaranKelompok != null
        ? await muatPembayaranKelompok()
        : muatTransaksi == null
        ? await _dbHelper.ambilSemuaPembayaranKelompok()
        : <Map<String, dynamic>>[];
    final muatJadwalAngsuran = widget.muatJadwalAngsuran;
    final jadwalAngsuran = muatJadwalAngsuran != null
        ? await muatJadwalAngsuran()
        : muatTransaksi == null
        ? await _dbHelper.ambilSemuaJadwalAngsuran()
        : <Map<String, dynamic>>[];
    final rekening = muatTransaksi == null
        ? await _dbHelper.ambilSemuaRekening()
        : _rekening;
    final transfer = muatTransaksi == null
        ? await _dbHelper.ambilSemuaTransfer()
        : _semuaTransfer;
    final kategoriBuatan = muatTransaksi == null
        ? await _dbHelper.ambilKategoriBuatan()
        : _kategoriBuatan;
    final penjualan = muatTransaksi == null
        ? await _dbHelper.ambilSemuaPenjualan()
        : _penjualan;
    final produkJualan = muatTransaksi == null
        ? await _dbHelper.ambilSemuaProdukJualan()
        : _produkJualan;
    if (!mounted || generasi != _generasiMuatData) return;
    _perbaruiTampilan(() {
      _semuaData = data;
      _semuaAngsuran = angsuran;
      _semuaPembayaranKelompok = pembayaranKelompok;
      _semuaJadwalAngsuran = jadwalAngsuran;
      _rekening = rekening;
      _semuaTransfer = transfer;
      _kategoriBuatan = kategoriBuatan;
      _penjualan = penjualan;
      _produkJualan = produkJualan;
    });
  }

  Future<void> _imporNotifikasiTertunda() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final berjalan = _imporNotifikasiBerjalan;
    if (berjalan != null) return berjalan;
    final operasi = _bacaNotifikasiTertunda();
    _imporNotifikasiBerjalan = operasi;
    try {
      await operasi;
    } finally {
      _imporNotifikasiBerjalan = null;
    }
  }

  Future<void> _bacaNotifikasiTertunda() async {
    final notifikasi =
        await _HalamanUtamaState._saluranNotifikasi
            .invokeListMethod<Map<Object?, Object?>>(
              'ambilNotifikasiTransaksi',
            ) ??
        [];
    final ids = <String>[];
    for (final data in notifikasi) {
      final id = data['id'];
      if (id is! String || id.isEmpty) {
        throw const FormatException('ID notifikasi transaksi tidak valid.');
      }
      final ditambahkan = await _dbHelper.tambahTransaksiNotifikasi({
        'id': id,
        'nominal': data['nominal'],
        'jenis': data['jenis'],
        'aplikasi': data['aplikasi'],
        'tanggal': data['tanggal'],
      });
      if (ditambahkan) _autoBackup.jadwalkanAutoBackup();
      ids.add(id);
    }
    if (ids.isNotEmpty) {
      await _HalamanUtamaState._saluranNotifikasi.invokeMethod<void>(
        'konfirmasiNotifikasiTransaksi',
        {'ids': ids},
      );
    }
  }

  void _laporkanKesalahanNotifikasi(String pesan) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(pesan)));
    });
  }
}
