import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:pencatat_keuangan_pribadi/services/google_drive_backup.dart';
import 'package:pencatat_keuangan_pribadi/services/layanan_auto_backup.dart';
import 'package:pencatat_keuangan_pribadi/services/user_account_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Akun implements LayananAkunPengguna {
  String email = 'user@example.com';
  @override
  bool get tersedia => true;
  @override
  Future<({String uid, String email})?> identitasGoogle() async =>
      (uid: 'uid', email: email);
  @override
  Future<ProfilPengguna?> masukDenganGoogle() async => null;
  @override
  Future<ProfilPengguna?> muatProfil() async => null;
  @override
  Future<void> keluar() async {}
  @override
  Future<ProfilPengguna> simpanProfil({
    required String uid,
    String? nama,
    String? nomorTelepon,
  }) => throw UnimplementedError();
}

class _Drive implements LayananCadanganGoogle, LayananPemulihanOtomatisGoogle {
  _Drive(this.db);
  final DBHelper db;
  String email = 'user@example.com';
  bool gagal = false;
  String? cadangan;
  int unggahan = 0;
  Completer<void>? tungguUnduhan;
  Completer<void>? mulaiUnduhan;
  Completer<void>? tungguUnggahan;
  Completer<void>? mulaiUnggahan;
  Completer<void>? tungguPemeriksaan;
  Completer<void>? mulaiPemeriksaan;

  @override
  bool get tersedia => true;
  @override
  Future<String?> muatAkun() async => email;
  @override
  Future<String?> masuk() async => email;
  @override
  Future<void> keluar() async {}
  @override
  Future<DateTime?> waktuCadangan() async =>
      cadangan == null ? null : DateTime.utc(2026);
  @override
  Future<void> buatCadangan({
    required String uid,
    required Future<void> Function() pastikanAkun,
  }) async {
    mulaiPemeriksaan?.complete();
    await tungguPemeriksaan?.future;
    await pastikanAkun();
    unggahan++;
    mulaiUnggahan?.complete();
    await tungguUnggahan?.future;
    if (gagal) throw StateError('offline');
    cadangan = await db.buatDataCadangan();
  }

  @override
  Future<void> pulihkanJikaKosong({
    required String uid,
    required Future<void> Function() pastikanAkun,
  }) async {
    mulaiUnduhan?.complete();
    await tungguUnduhan?.future;
    await pastikanAkun();
    await db.pulihkanDataCadangan(cadangan!, hanyaJikaKosong: true);
  }

  @override
  Future<void> pulihkanCadangan({
    required String uid,
    required Future<void> Function() pastikanAkun,
  }) async => db.pulihkanDataCadangan(cadangan!);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('antrean, debounce, keamanan akun dan pemulihan atomik', () async {
    SharedPreferences.setMockInitialValues({});
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final root = await Directory.systemTemp.createTemp('auto_backup_test_');
    await databaseFactory.setDatabasesPath(root.path);
    final db = DBHelper();
    final sqlite = await db.database;
    final drive = _Drive(db);
    final akun = _Akun();
    final layanan = LayananAutoBackup(
      drive: drive,
      akun: akun,
      database: db,
      debounce: const Duration(milliseconds: 40),
    );
    addTearDown(() async {
      layanan.dispose();
      await sqlite.close();
      await for (final entry in root.list()) {
        if (entry is File) await entry.delete();
      }
      await root.delete();
    });
    final prefs = await SharedPreferences.getInstance();
    Future<void> tunggu() =>
        Future<void>.delayed(const Duration(milliseconds: 180));

    await sqlite.insert('transaksi', {
      'judul': 'Lama',
      'nominal': 100,
      'jenis': 'pemasukan',
      'tanggal': '2026-01-01',
    });
    drive.gagal = true;
    layanan.jadwalkanAutoBackup();
    layanan.jadwalkanAutoBackup();
    layanan.jadwalkanAutoBackup();
    layanan.lanjutkanAntrean();
    await tunggu();
    expect(drive.unggahan, 1);
    expect(prefs.getBool(LayananAutoBackup.kunciPerluBackup), isTrue);

    drive.gagal = false;
    drive.email = 'lain@example.com';
    layanan.lanjutkanAntrean();
    await tunggu();
    expect(drive.unggahan, 1);
    expect(prefs.getBool(LayananAutoBackup.kunciPerluBackup), isTrue);
    drive.email = akun.email;
    layanan.lanjutkanAntrean();
    await tunggu();
    expect(drive.unggahan, 2);
    expect(prefs.getBool(LayananAutoBackup.kunciPerluBackup), isFalse);
    expect(prefs.getString(LayananAutoBackup.kunciWaktuBackup), isNotNull);

    drive.mulaiUnggahan = Completer<void>();
    drive.tungguUnggahan = Completer<void>();
    layanan.jadwalkanAutoBackup();
    await drive.mulaiUnggahan!.future;
    layanan.jadwalkanAutoBackup();
    drive.mulaiUnggahan = null;
    drive.tungguUnggahan!.complete();
    drive.tungguUnggahan = null;
    await tunggu();
    expect(drive.unggahan, 4);
    expect(prefs.getBool(LayananAutoBackup.kunciPerluBackup), isFalse);

    expect(await layanan.cekDanPulihkanOtomatis(), isFalse);
    await sqlite.delete('transaksi');
    drive.mulaiUnduhan = Completer<void>();
    drive.tungguUnduhan = Completer<void>();
    final pemulihan = layanan.cekDanPulihkanOtomatis();
    await drive.mulaiUnduhan!.future;
    await sqlite.insert('transaksi', {
      'judul': 'Baru',
      'nominal': 200,
      'jenis': 'pemasukan',
      'tanggal': '2026-01-02',
    });
    drive.tungguUnduhan!.complete();
    expect(await pemulihan, isFalse);
    expect((await sqlite.query('transaksi')).single['judul'], 'Baru');

    drive.mulaiUnduhan = null;
    drive.tungguUnduhan = null;
    await sqlite.delete('transaksi');
    expect(await layanan.cekDanPulihkanOtomatis(), isTrue);
    expect((await sqlite.query('transaksi')).single['judul'], 'Lama');

    await sqlite.delete('transaksi');
    await sqlite.update('rekening', {'saldo_awal': 1});
    expect(await layanan.cekDanPulihkanOtomatis(), isFalse);
    await sqlite.update('rekening', {'saldo_awal': 0});
    await sqlite.insert('kategori_buatan', {
      'kunci': 'tes',
      'nama': 'Tes',
      'ikon': 'category',
    });
    expect(await layanan.cekDanPulihkanOtomatis(), isFalse);

    expect((await layanan.muatPengaturan('uid')).aktif, isTrue);
    expect((await layanan.muatPengaturan('uid')).waktu, isNotNull);
    expect((await layanan.muatPengaturan('akun-lain')).waktu, isNull);
    await layanan.aturAktif('uid', false);
    layanan.jadwalkanAutoBackup();
    await tunggu();
    layanan.lanjutkanAntrean();
    await tunggu();
    expect(drive.unggahan, 4);
    expect(prefs.getBool(LayananAutoBackup.kunciPerluBackup), isTrue);
    expect((await layanan.muatPengaturan('uid')).aktif, isFalse);
    expect((await layanan.muatPengaturan('akun-lain')).aktif, isTrue);
    await layanan.aturAktif('uid', true);
    await tunggu();
    expect(drive.unggahan, 5);
    expect(prefs.getBool(LayananAutoBackup.kunciPerluBackup), isFalse);

    drive.mulaiPemeriksaan = Completer<void>();
    drive.tungguPemeriksaan = Completer<void>();
    layanan.jadwalkanAutoBackup();
    await drive.mulaiPemeriksaan!.future;
    await layanan.aturAktif('uid', false);
    drive.mulaiPemeriksaan = null;
    drive.tungguPemeriksaan!.complete();
    drive.tungguPemeriksaan = null;
    await tunggu();
    expect(drive.unggahan, 5);
    expect(prefs.getBool(LayananAutoBackup.kunciPerluBackup), isTrue);
    await layanan.aturAktif('uid', true);
    await tunggu();
    expect(drive.unggahan, 6);
    expect(prefs.getBool(LayananAutoBackup.kunciPerluBackup), isFalse);
  });
}
