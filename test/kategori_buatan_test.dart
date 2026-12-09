import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/services/app_security.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:pencatat_keuangan_pribadi/main.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _PenyimpananPalsu implements PenyimpananAman {
  final _nilai = <String, String>{};

  @override
  Future<String?> baca(String kunci) async => _nilai[kunci];

  @override
  Future<void> simpan(String kunci, String nilai) async =>
      _nilai[kunci] = nilai;

  @override
  Future<void> hapus(String kunci) async {
    _nilai.remove(kunci);
  }
}

void main() {
  testWidgets('custom categories migrate, persist, restore and delete safely', (
    tester,
  ) async {
    await tester.runAsync(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final directory = await Directory.systemTemp.createTemp('kategori_test_');
      await databaseFactory.setDatabasesPath(directory.path);
      final legacy = await databaseFactory.openDatabase(
        path.join(directory.path, 'keuangan_pribadi.db'),
        options: OpenDatabaseOptions(
          version: 16,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE rekening (
                id INTEGER PRIMARY KEY, nama TEXT NOT NULL,
                saldo_awal INTEGER NOT NULL DEFAULT 0, dibuat_pada TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE transaksi (
                id INTEGER PRIMARY KEY AUTOINCREMENT, judul TEXT, nominal INTEGER,
                jenis TEXT, rekening_id INTEGER REFERENCES rekening(id),
                kategori TEXT, kategori_ikon TEXT, nama_orang TEXT, nomor_hp TEXT,
                tanggal TEXT, dibuat_pada TEXT, lunas INTEGER,
                ditandai_lunas INTEGER NOT NULL DEFAULT 0, ditandai_lunas_pada TEXT,
                uang_muka INTEGER NOT NULL DEFAULT 0, bunga_cicilan INTEGER NOT NULL DEFAULT 0,
                siklus_tagihan INTEGER NOT NULL DEFAULT 0
              )
            ''');
            await db.execute('''
              CREATE TABLE angsuran (
                id INTEGER PRIMARY KEY AUTOINCREMENT, transaksi_id INTEGER NOT NULL,
                nominal INTEGER NOT NULL, tanggal TEXT NOT NULL, keterangan TEXT NOT NULL DEFAULT '',
                gunakan_nomor_urut INTEGER NOT NULL DEFAULT 1, dibuat_pada TEXT,
                arus_pembayaran_id INTEGER,
                FOREIGN KEY(transaksi_id) REFERENCES transaksi(id) ON DELETE CASCADE
              )
            ''');
            await db.execute('''
              CREATE TABLE jadwal_angsuran (
                id INTEGER PRIMARY KEY AUTOINCREMENT, transaksi_id INTEGER NOT NULL,
                nomor INTEGER NOT NULL, nominal INTEGER NOT NULL,
                tanggal_jatuh_tempo TEXT NOT NULL, angsuran_id INTEGER UNIQUE,
                FOREIGN KEY(transaksi_id) REFERENCES transaksi(id) ON DELETE CASCADE,
                FOREIGN KEY(angsuran_id) REFERENCES angsuran(id) ON DELETE SET NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE pembayaran_kelompok (
                id INTEGER PRIMARY KEY AUTOINCREMENT, nama_kunci TEXT NOT NULL,
                jenis TEXT NOT NULL, siklus_tagihan INTEGER NOT NULL,
                nominal INTEGER NOT NULL, tanggal TEXT NOT NULL, dibuat_pada TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE transfer (
                id INTEGER PRIMARY KEY, rekening_asal_id INTEGER NOT NULL,
                rekening_tujuan_id INTEGER NOT NULL, nominal INTEGER NOT NULL,
                tanggal TEXT NOT NULL, keterangan TEXT NOT NULL
              )
            ''');
            await db.execute(
              'CREATE TABLE sumber_notifikasi (notification_id TEXT PRIMARY KEY)',
            );
            await db.insert('rekening', {
              'id': 1,
              'nama': 'Kas',
              'saldo_awal': 1000,
              'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
            });
            for (final kategori in [
              'Warung Lama',
              'warung lama',
              'Transportasi',
            ]) {
              await db.insert('transaksi', {
                'judul': 'Lama',
                'nominal': 10,
                'jenis': 'pengeluaran',
                'rekening_id': 1,
                'kategori': kategori,
                'kategori_ikon': 'flight',
                'tanggal': '2026-01-01',
                'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
                'lunas': 0,
              });
            }
          },
        ),
      );
      await legacy.close();
      final helper = DBHelper();
      final db = await helper.database;
      SharedPreferences.setMockInitialValues({});
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() async {
        debugDefaultTargetPlatformOverride = null;
        if (db.isOpen) await db.close();
        await directory.delete(recursive: true);
      });

      expect(await helper.ambilKategoriBuatan(), [
        {'kunci': 'warung lama', 'nama': 'warung lama', 'ikon': 'flight'},
      ]);
      final awal = await helper.ambilSemuaTransaksi();
      await db.execute('''
        CREATE TRIGGER gagal_kategori BEFORE INSERT ON kategori_buatan
        BEGIN SELECT RAISE(ABORT, 'gagal'); END
      ''');
      await expectLater(
        helper.tambahTransaksi({
          'judul': 'Tidak tersimpan',
          'nominal': 10,
          'jenis': 'pengeluaran',
          'rekening_id': 1,
          'tanggal': '2026-01-01',
          'kategori': 'Uji gagal',
          'kategori_ikon': 'flight',
          'simpan_kategori_baru': true,
        }),
        throwsA(isA<DatabaseException>()),
      );
      await db.execute('DROP TRIGGER gagal_kategori');
      expect(await helper.ambilSemuaTransaksi(), hasLength(awal.length));

      final keamanan = AppSecurityService(
        penyimpanan: _PenyimpananPalsu(),
        iterations: 100,
        penghitungHashPin: (pin, salt, iterations) async => [
          ...pin.codeUnits,
          ...salt,
        ],
      );
      Future<void> tunggu(bool Function() kondisi) async {
        for (var i = 0; i < 100; i++) {
          if (kondisi()) return;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
        fail('Perubahan kategori tidak selesai.');
      }

      await tester.pumpWidget(AplikasiKeuangan(keamanan: keamanan));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arus Kas'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('judul-transaksi')), 'Baru');
      await tester.enterText(find.byKey(const Key('nominal-transaksi')), '25');
      final dropdown = find.byKey(const Key('dropdown-kategori-transaksi'));
      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      final lainnya = find.byKey(const ValueKey('pilih-kategori-Lainnya')).last;
      await tester.ensureVisible(lainnya);
      await tester.tap(lainnya);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('pilih-ikon-kategori-flight')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('kategori-transaksi')),
        'Proyek Khusus',
      );
      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.tap(find.text('Simpan Catatan'));
      await tunggu(() => find.text('Simpan Catatan').evaluate().isEmpty);
      expect(
        (await helper.ambilKategoriBuatan()).singleWhere(
          (item) => item['kunci'] == 'proyek khusus',
        )['ikon'],
        'flight',
      );

      final backup = await helper.buatDataCadangan();
      final backupData = jsonDecode(backup) as Map<String, dynamic>;
      expect(backupData['versi'], 8);
      expect(backupData['kategori_buatan'], hasLength(2));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(AplikasiKeuangan(keamanan: keamanan));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arus Kas'));
      await tester.pumpAndSettle();
      await tunggu(() => find.text('Baru').evaluate().isNotEmpty);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('judul-transaksi')),
        'Dipakai lagi',
      );
      await tester.enterText(find.byKey(const Key('nominal-transaksi')), '50');
      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      final pilih = find
          .byKey(const ValueKey('pilih-kategori-buatan-proyek khusus'))
          .last;
      await tester.ensureVisible(pilih);
      await tester.tap(pilih);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('kategori-transaksi')), findsNothing);
      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.tap(find.text('Simpan Catatan'));
      await tunggu(() => find.text('Simpan Catatan').evaluate().isEmpty);
      final dipakai = (await helper.ambilSemuaTransaksi()).singleWhere(
        (item) => item['judul'] == 'Dipakai lagi',
      );
      expect(dipakai['kategori'], 'Proyek Khusus');
      expect(dipakai['kategori_ikon'], 'flight');

      await tester.tap(
        find.byKey(ValueKey('transaksi-harian-${dipakai['id']}')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('edit-transaksi-${dipakai['id']}')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('kategori-transaksi')), findsNothing);
      final kelola = find.byKey(const Key('kelola-kategori-buatan'));
      await tester.ensureVisible(kelola);
      await tester.tap(kelola);
      await tester.pumpAndSettle();
      final hapus = find.byKey(const ValueKey('hapus-kategori-proyek khusus'));
      await tester.tap(hapus);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('konfirmasi-hapus-kategori')));
      await tunggu(() => hapus.evaluate().isEmpty);
      await tester.tap(find.text('Tutup').last);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('kategori-transaksi')))
            .controller!
            .text,
        'Proyek Khusus',
      );
      await tester.ensureVisible(
        find.byKey(const Key('simpan-perubahan-transaksi')),
      );
      await tester.tap(find.byKey(const Key('simpan-perubahan-transaksi')));
      await tunggu(
        () => find
            .byKey(const Key('simpan-perubahan-transaksi'))
            .evaluate()
            .isEmpty,
      );
      expect(
        (await helper.ambilKategoriBuatan()).where(
          (item) => item['kunci'] == 'proyek khusus',
        ),
        isEmpty,
      );
      expect(
        (await helper.ambilSemuaTransaksi()).singleWhere(
          (item) => item['id'] == dipakai['id'],
        )['kategori'],
        'Proyek Khusus',
      );
      final setelahHapus = await helper.buatDataCadangan();
      await helper.pulihkanDataCadangan(setelahHapus);
      expect(
        (await helper.ambilKategoriBuatan()).where(
          (item) => item['kunci'] == 'proyek khusus',
        ),
        isEmpty,
      );
      await helper.pulihkanDataCadangan(backup);
      expect(
        (await helper.ambilKategoriBuatan()).where(
          (item) => item['kunci'] == 'proyek khusus',
        ),
        hasLength(1),
      );
      final lama = jsonDecode(backup) as Map<String, dynamic>;
      lama['versi'] = 4;
      lama.remove('kategori_buatan');
      await helper.pulihkanDataCadangan(jsonEncode(lama));
      expect(
        (await helper.ambilKategoriBuatan()).where(
          (item) => item['kunci'] == 'proyek khusus',
        ),
        hasLength(1),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
