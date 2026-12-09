import 'dart:math' as math;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' show DatabaseException;
import 'package:url_launcher/url_launcher.dart';

import 'access_gate.dart';
import '../services/app_security.dart';
import '../services/db_helper.dart';
import '../services/google_drive_backup.dart';
import '../services/layanan_auto_backup.dart';
import '../widgets/ikon_judul_appbar.dart';
import '../constants/localization.dart';
import 'struk_toko.dart';
import '../services/user_account_service.dart';
import 'user_menu.dart';

part '../widgets/komponen_bersama.dart';
part 'bukti_pembayaran.dart';
part 'detail_hutang_piutang.dart';
part 'daftar_produk.dart';
part 'detail_rekap_toko.dart';
part 'halaman_utama.dart';
part 'halaman_utama/data_halaman_utama.dart';
part 'halaman_utama/komponen_transaksi.dart';
part 'halaman_utama/transaksi_harian.dart';
part 'halaman_utama/detail_transaksi_harian.dart';
part 'halaman_utama/tab_hutang.dart';
part 'halaman_utama/detail_orang.dart';
part 'halaman_utama/kontak_whatsapp.dart';
part 'halaman_utama/aksi_kelompok_tagihan.dart';
part 'halaman_utama/arus_tagihan.dart';
part 'halaman_utama/form_tambah_transaksi.dart';
part 'halaman_utama/tab_rekening.dart';
part 'halaman_utama/tab_toko.dart';
part 'halaman_utama/laporan.dart';
part 'halaman_utama/detail_rekap.dart';
part 'halaman_utama/navigasi_pengguna.dart';
part 'halaman_utama/aksi_tagihan.dart';
part 'halaman_utama/rekening.dart';
part 'halaman_utama/pembayaran_tagihan.dart';
part 'halaman_utama/form_transaksi.dart';
part 'halaman_utama/dashboard.dart';
part 'halaman_utama/daftar_tagihan.dart';
part 'halaman_utama/tampilan_halaman_utama.dart';

class AplikasiKeuangan extends StatefulWidget {
  const AplikasiKeuangan({
    super.key,
    this.muatTransaksi,
    this.muatAngsuran,
    this.muatPembayaranKelompok,
    this.muatJadwalAngsuran,
    this.simpanTransaksi,
    this.ubahTransaksi,
    this.hapusTransaksi,
    this.ubahNamaOrangTagihan,
    this.hapusTagihanOrang,
    this.catatArusTagihan,
    this.simpanAngsuran,
    this.simpanAngsuranDenganMetadata,
    this.aturJadwalAngsuran,
    this.ubahAngsuran,
    this.hapusAngsuran,
    this.hapusPembayaranNonCicilan,
    this.ubahStatusLunas,
    this.layananCadanganGoogle,
    this.layananAkunPengguna,
    this.keamanan,
  });

  final PemuatanTransaksi? muatTransaksi;
  final PemuatanAngsuran? muatAngsuran;
  final PemuatanAngsuran? muatPembayaranKelompok;
  final PemuatanJadwalAngsuran? muatJadwalAngsuran;
  final PencatatanTransaksi? simpanTransaksi;
  final PerubahanTransaksi? ubahTransaksi;
  final PenghapusanTransaksi? hapusTransaksi;
  final PerubahanNamaOrangTagihan? ubahNamaOrangTagihan;
  final PenghapusanTagihanOrang? hapusTagihanOrang;
  final PencatatanArusTagihan? catatArusTagihan;
  final PencatatanAngsuran? simpanAngsuran;
  final SimpanAngsuranDenganMetadata? simpanAngsuranDenganMetadata;
  final AturJadwalAngsuran? aturJadwalAngsuran;
  final PerubahanAngsuran? ubahAngsuran;
  final PenghapusanAngsuran? hapusAngsuran;
  final PenghapusanPembayaranNonCicilan? hapusPembayaranNonCicilan;
  final PerubahanStatusLunas? ubahStatusLunas;
  final LayananCadanganGoogle? layananCadanganGoogle;
  final LayananAkunPengguna? layananAkunPengguna;
  final AppSecurityService? keamanan;

  @override
  State<AplikasiKeuangan> createState() => _AplikasiKeuanganState();
}

class _AplikasiKeuanganState extends State<AplikasiKeuangan> {
  static const _kunciBahasa = 'pengaturan_bahasa';
  static const _kunciTema = 'pengaturan_tema';
  static const _kunciUkuranTeks = 'pengaturan_ukuran_teks';
  static const _kunciJenisHuruf = 'pengaturan_jenis_huruf';

  String _bahasa = 'id';
  String _tema = 'system';
  String _ukuranTeks = 'normal';
  String _jenisHuruf = 'default';
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _muatPengaturan();
  }

  Future<void> _muatPengaturan() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _bahasa = preferences.getString(_kunciBahasa) == 'en' ? 'en' : 'id';
        _tema = _nilaiValid(preferences.getString(_kunciTema), const {
          'system',
          'light',
          'dark',
        }, 'system');
        _ukuranTeks = _nilaiValid(
          preferences.getString(_kunciUkuranTeks),
          const {'small', 'normal', 'large'},
          'normal',
        );
        _jenisHuruf = _nilaiValid(
          preferences.getString(_kunciJenisHuruf),
          const {'default', 'serif', 'monospace', 'lato', 'roboto-condensed'},
          'default',
        );
      });
    } catch (error) {
      _tampilkanKesalahanPengaturan('Pengaturan gagal dimuat: $error');
    }
  }

  String _nilaiValid(String? nilai, Set<String> pilihan, String defaultValue) =>
      nilai != null && pilihan.contains(nilai) ? nilai : defaultValue;

  Future<void> _simpanPengaturan({
    required String bahasa,
    required String tema,
    required String ukuranTeks,
    required String jenisHuruf,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final hasil = await Future.wait([
      preferences.setString(_kunciBahasa, bahasa),
      preferences.setString(_kunciTema, tema),
      preferences.setString(_kunciUkuranTeks, ukuranTeks),
      preferences.setString(_kunciJenisHuruf, jenisHuruf),
    ]);
    if (hasil.any((berhasil) => !berhasil)) {
      throw StateError('Pengaturan aplikasi gagal disimpan.');
    }
    if (!mounted) return;
    setState(() {
      _bahasa = bahasa;
      _tema = tema;
      _ukuranTeks = ukuranTeks;
      _jenisHuruf = jenisHuruf;
    });
  }

  void _tampilkanKesalahanPengaturan(String pesan) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(content: Text(pesan)),
      );
    });
  }

  ThemeData _buatTema(Brightness brightness) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.teal,
        brightness: brightness,
      ),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(centerTitle: false, titleSpacing: 16),
      fontFamily: switch (_jenisHuruf) {
        'serif' => 'serif',
        'monospace' => 'monospace',
        'lato' => 'Lato',
        'roboto-condensed' => 'RobotoCondensed',
        _ => null,
      },
    );
  }

  double get _faktorUkuranTeks => switch (_ukuranTeks) {
    'small' => 0.9,
    'large' => 1.15,
    _ => 1.0,
  };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SAH Keuangan',
      locale: Locale(_bahasa),
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      scaffoldMessengerKey: _scaffoldMessengerKey,
      theme: _buatTema(Brightness.light),
      darkTheme: _buatTema(Brightness.dark),
      themeMode: switch (_tema) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(_faktorUkuranTeks)),
        child: child ?? const SizedBox.shrink(),
      ),
      home: GerbangAkses(
        keamanan: widget.keamanan,
        layananGoogle: widget.layananCadanganGoogle,
        pembangunHalaman: (keamanan, layananGoogle, perbaruiKeamanan) =>
            HalamanUtama(
              muatTransaksi: widget.muatTransaksi,
              muatAngsuran: widget.muatAngsuran,
              muatPembayaranKelompok: widget.muatPembayaranKelompok,
              muatJadwalAngsuran: widget.muatJadwalAngsuran,
              simpanTransaksi: widget.simpanTransaksi,
              ubahTransaksi: widget.ubahTransaksi,
              hapusTransaksi: widget.hapusTransaksi,
              ubahNamaOrangTagihan: widget.ubahNamaOrangTagihan,
              hapusTagihanOrang: widget.hapusTagihanOrang,
              catatArusTagihan: widget.catatArusTagihan,
              simpanAngsuran: widget.simpanAngsuran,
              simpanAngsuranDenganMetadata: widget.simpanAngsuranDenganMetadata,
              aturJadwalAngsuran: widget.aturJadwalAngsuran,
              ubahAngsuran: widget.ubahAngsuran,
              hapusAngsuran: widget.hapusAngsuran,
              hapusPembayaranNonCicilan: widget.hapusPembayaranNonCicilan,
              ubahStatusLunas: widget.ubahStatusLunas,
              keamanan: keamanan,
              layananCadanganGoogle: layananGoogle,
              layananAkunPengguna: widget.layananAkunPengguna,
              perbaruiKeamanan: perbaruiKeamanan,
              bahasa: _bahasa,
              tema: _tema,
              ukuranTeks: _ukuranTeks,
              jenisHuruf: _jenisHuruf,
              simpanPengaturan: _simpanPengaturan,
            ),
      ),
    );
  }
}
