part of '../aplikasi_keuangan.dart';

extension _NavigasiPengguna on _HalamanUtamaState {
  Future<void> _bukaMenuPengguna() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => HalamanMenuPengguna(
          keamanan: widget.keamanan,
          layananGoogle: widget.layananCadanganGoogle,
          layananAkun: _layananAkun,
          perbaruiKeamanan: widget.perbaruiKeamanan,
          muatUlangData: _muatData,
          cekPemulihanOtomatis: _cekPemulihanOtomatis,
          jadwalkanAutoBackup: _autoBackup.jadwalkanAutoBackup,
          layananAutoBackup: _autoBackup,
          bahasa: widget.bahasa,
          tema: widget.tema,
          ukuranTeks: widget.ukuranTeks,
          jenisHuruf: widget.jenisHuruf,
          simpanPengaturan: widget.simpanPengaturan,
          modeToko: _modeToko,
          simpanModeToko: _simpanModeToko,
        ),
      ),
    );
    if (mounted) {
      _perbaruiTampilan(() => _versiFotoProfil++);
      await _muatData();
    }
  }

  Future<void> _pilihTahunLaporan() async {
    final tanggal = await showDatePicker(
      context: context,
      initialDate: DateTime(_tahunTerpilih),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDatePickerMode: DatePickerMode.year,
      helpText: teksLokal(context, 'PILIH TAHUN LAPORAN'),
    );
    if (tanggal != null && mounted) {
      _perbaruiTampilan(() => _tahunTerpilih = tanggal.year);
    }
  }

  Future<void> _pilihRentangLaporan() async {
    final rentang = await showDateRangePicker(
      context: context,
      initialDateRange: _rentangKustom,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: teksLokal(context, 'PILIH RENTANG TANGGAL'),
    );
    if (rentang != null && mounted) {
      _perbaruiTampilan(() => _rentangKustom = rentang);
    }
  }

  Future<void> _pilihTanggalPeriode() {
    return switch (_modePeriode) {
      _ModePeriodeLaporan.bulanan => Future<void>.value(),
      _ModePeriodeLaporan.tahunan => _pilihTahunLaporan(),
      _ModePeriodeLaporan.kustom => _pilihRentangLaporan(),
    };
  }

  // Hitung total berdasarkan jenis
}
