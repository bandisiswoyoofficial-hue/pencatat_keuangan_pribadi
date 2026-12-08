part of '../aplikasi_keuangan.dart';

extension _AksiTagihan on _HalamanUtamaState {
  Future<void> _hapusPembayaranKelompok(int id) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text.label('Hapus pembayaran?'),
        content: const Text.label(
          'Pembayaran akan dihapus dan sisa tagihan akan dihitung ulang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text.label('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text.label('Hapus'),
          ),
        ],
      ),
    );
    if (konfirmasi != true ||
        !mounted ||
        _menghapusPembayaranKelompok.contains(id)) {
      return;
    }
    _perbaruiTampilan(() => _menghapusPembayaranKelompok.add(id));
    var dihapus = false;
    try {
      await _dbHelper.hapusPembayaranKelompok(id);
      dihapus = true;
      await _muatDataSetelahPerubahan();
    } on StateError catch (error) {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Pembayaran dihapus, tetapi data gagal diperbarui.'
              : error.message.toString(),
        );
      }
    } on DatabaseException {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Pembayaran dihapus, tetapi data gagal diperbarui.'
              : 'Pembayaran gagal dihapus. Coba lagi.',
        );
      }
    } on PlatformException {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Pembayaran dihapus, tetapi data gagal diperbarui.'
              : 'Pembayaran gagal dihapus. Coba lagi.',
        );
      }
    } finally {
      if (mounted) {
        _perbaruiTampilan(() => _menghapusPembayaranKelompok.remove(id));
      }
    }
  }

  int _sisaTagihan(Map<String, dynamic> item) {
    if (item['lunas'] == 1 || item['ditandai_lunas'] == 1) return 0;
    final totalTerbayar = item['total_terbayar'] as int? ?? 0;
    final sisa = totalKewajibanTagihan(item) - totalTerbayar;
    return sisa > 0 ? sisa : 0;
  }

  Future<void> _lunasiKelompok(
    String nama,
    String jenis,
    int siklus,
    int nominal,
  ) async {
    final kunci = _kunciNamaTagihan(nama);
    if (_kelompokTagihanDiproses.contains(kunci)) return;
    _perbaruiTampilan(() => _kelompokTagihanDiproses.add(kunci));
    var tersimpan = false;
    try {
      final konfirmasi = await _konfirmasiPembayaran(
        context,
        pertanyaan:
            '${teksLokal(context, 'Lunasi sisa tagihan non-cicilan')} ${_formatRupiah.format(nominal)}?',
        rekening: _rekening,
      );
      if (konfirmasi == null || !mounted) return;
      final tanggal = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final catat = widget.catatArusTagihan;
      if (catat != null) {
        await catat(
          namaOrang: nama,
          jenis: jenis,
          terima: jenis == 'piutang',
          nominal: nominal,
          tanggal: tanggal,
          keterangan: '',
          siklusTagihan: siklus,
          pengaruhiSaldo: konfirmasi.pengaruhiSaldo! ? 1 : 0,
          rekeningId: konfirmasi.rekeningId,
          buktiPembayaran: konfirmasi.bukti,
        );
      } else {
        await _dbHelper.catatArusTagihan(
          namaOrang: nama,
          jenis: jenis,
          terima: jenis == 'piutang',
          nominal: nominal,
          tanggal: tanggal,
          keterangan: '',
          siklusTagihan: siklus,
          pengaruhiSaldo: konfirmasi.pengaruhiSaldo! ? 1 : 0,
          rekeningId: konfirmasi.rekeningId,
          buktiPembayaran: konfirmasi.bukti,
          harusLunas: true,
        );
      }
      tersimpan = true;
      await _muatDataSetelahPerubahan();
    } on ArgumentError catch (error) {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          tersimpan
              ? 'Pembayaran tersimpan, tetapi data gagal diperbarui.'
              : teksLokal(context, error.message.toString()),
        );
      }
    } on StateError catch (error) {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          tersimpan
              ? 'Pembayaran tersimpan, tetapi data gagal diperbarui.'
              : teksLokal(context, error.message.toString()),
        );
      }
    } on DatabaseException {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          tersimpan
              ? 'Pembayaran tersimpan, tetapi data gagal diperbarui.'
              : 'Pembayaran gagal disimpan. Coba lagi.',
        );
      }
    } on PlatformException {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          tersimpan
              ? 'Pembayaran tersimpan, tetapi data gagal diperbarui.'
              : 'Pembayaran gagal disimpan. Coba lagi.',
        );
      }
    } on FormatException {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          tersimpan
              ? 'Pembayaran tersimpan, tetapi data gagal diperbarui.'
              : 'Pembayaran gagal disimpan. Coba lagi.',
        );
      }
    } finally {
      if (mounted) {
        _perbaruiTampilan(() => _kelompokTagihanDiproses.remove(kunci));
      }
    }
  }

  Future<bool> _hapusTransaksiTagihan(Map<String, dynamic> item) async {
    final id = item['id'] as int;
    if (_menghapusTagihan.contains(id)) return false;
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text.label('Hapus transaksi?'),
        content: const Text.label(
          'Transaksi dan seluruh riwayat pembayarannya akan dihapus permanen. '
          'Data yang dihapus tidak lagi masuk ke laporan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text.label('Batal'),
          ),
          TextButton(
            key: const Key('konfirmasi-hapus-tagihan'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text.label('Hapus'),
          ),
        ],
      ),
    );
    if (konfirmasi != true || !mounted || _menghapusTagihan.contains(id)) {
      return false;
    }

    _perbaruiTampilan(() => _menghapusTagihan.add(id));
    var dihapus = false;
    try {
      final hapus = widget.hapusTransaksi ?? _dbHelper.hapusTransaksi;
      final jumlahDihapus = await hapus(id);
      if (jumlahDihapus != 1) {
        throw StateError('Transaksi tidak ditemukan.');
      }
      dihapus = true;
      _riwayatCicilan.remove(id);
      await _muatDataSetelahPerubahan();
      return true;
    } on StateError catch (error) {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Transaksi dihapus, tetapi data gagal diperbarui.'
              : teksLokal(context, error.message.toString()),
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
    } on PlatformException {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Transaksi dihapus, tetapi data gagal diperbarui.'
              : 'Transaksi gagal dihapus. Coba lagi.',
        );
      }
    } finally {
      if (mounted) _perbaruiTampilan(() => _menghapusTagihan.remove(id));
    }
    return dihapus;
  }

  Future<void> _hapusPembayaranNonCicilan(Map<String, dynamic> item) async {
    final id = item['id'] as int;
    if (_menghapusPembayaran.contains(id)) return;
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text.label('Hapus pembayaran?'),
        content: const Text.label(
          'Pembayaran akan dihapus dan sisa tagihan akan dihitung ulang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text.label('Batal'),
          ),
          TextButton(
            key: const Key('konfirmasi-hapus-pembayaran'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text.label('Hapus'),
          ),
        ],
      ),
    );
    if (konfirmasi != true || !mounted || _menghapusPembayaran.contains(id)) {
      return;
    }

    _perbaruiTampilan(() => _menghapusPembayaran.add(id));
    var dihapus = false;
    try {
      final hapus =
          widget.hapusPembayaranNonCicilan ??
          _dbHelper.hapusPembayaranNonCicilan;
      await hapus(angsuranId: id);
      dihapus = true;
      _riwayatCicilan.clear();
      await _muatDataSetelahPerubahan();
    } on StateError catch (error) {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Pembayaran dihapus, tetapi data gagal diperbarui.'
              : error.message.toString(),
        );
      }
    } on DatabaseException {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Pembayaran dihapus, tetapi data gagal diperbarui.'
              : 'Pembayaran gagal dihapus. Coba lagi.',
        );
      }
    } on PlatformException {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Pembayaran dihapus, tetapi data gagal diperbarui.'
              : 'Pembayaran gagal dihapus. Coba lagi.',
        );
      }
    } on ArgumentError {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Pembayaran dihapus, tetapi data gagal diperbarui.'
              : 'Data pembayaran tidak valid.',
        );
      }
    } on FormatException {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Pembayaran dihapus, tetapi data gagal diperbarui.'
              : 'Data pembayaran tidak valid.',
        );
      }
    } finally {
      if (mounted) _perbaruiTampilan(() => _menghapusPembayaran.remove(id));
    }
  }
}
