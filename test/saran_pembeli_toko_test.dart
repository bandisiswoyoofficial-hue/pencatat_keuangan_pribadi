import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/services/app_security.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:pencatat_keuangan_pribadi/main.dart';
import 'package:pencatat_keuangan_pribadi/screens/user_menu.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _PenyimpananPalsu implements PenyimpananAman {
  final data = <String, String>{};

  @override
  Future<String?> baca(String kunci) async => data[kunci];
  @override
  Future<void> simpan(String kunci, String nilai) async => data[kunci] = nilai;
  @override
  Future<void> hapus(String kunci) async => data.remove(kunci);
}

void main() {
  testWidgets('kasbon menyarankan nama orang tanpa duplikasi', (tester) async {
    await tester.runAsync(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final direktori = await Directory.systemTemp.createTemp('pembeli_toko_');
      await databaseFactory.setDatabasesPath(direktori.path);
      SharedPreferences.setMockInitialValues({kunciModeToko: true});
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final helper = DBHelper();
      final db = await helper.database;
      addTearDown(() async {
        debugDefaultTargetPlatformOverride = null;
        await db.close();
        await direktori.delete(recursive: true);
      });

      for (final (nama, jenis) in [
        ('Budi', 'piutang'),
        (' bUDI ', 'hutang'),
        ('Budiman', 'piutang'),
      ]) {
        await helper.tambahTransaksi({
          'judul': 'Tagihan',
          'nama_orang': nama,
          'jenis': jenis,
          'nominal': 100,
          'tanggal': '2026-01-01',
          'lunas': 0,
        });
      }
      await helper.tambahTransaksi({
        'judul': 'Pemasukan',
        'nama_orang': 'Budiyono',
        'jenis': 'pemasukan',
        'rekening_id': 1,
        'nominal': 1,
        'tanggal': '2026-01-01',
        'lunas': 0,
      });

      Future<void> tunggu(bool Function() kondisi) async {
        for (var i = 0; i < 150; i++) {
          if (kondisi()) return;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
        fail('Data pembeli tidak dimuat.');
      }

      Future<void> tekan(Key key) async {
        await tester.ensureVisible(find.byKey(key));
        await tester.tap(find.byKey(key));
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(
        AplikasiKeuangan(
          keamanan: AppSecurityService(penyimpanan: _PenyimpananPalsu()),
        ),
      );
      await tester.pumpAndSettle();
      await tunggu(() => find.text('Toko').evaluate().isNotEmpty);
      await tester.tap(find.text('Hutang').last);
      await tester.pumpAndSettle();
      await tunggu(() => find.text('Budiman').evaluate().isNotEmpty);
      await tunggu(
        () => find.byType(LinearProgressIndicator).evaluate().isEmpty,
      );
      await tester.tap(find.text('Toko').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('nama-produk-penjualan')),
        'Token',
      );
      await tester.enterText(find.byKey(const Key('harga-modal-toko')), '30');
      await tester.enterText(find.byKey(const Key('harga-jual-toko')), '50');
      await tekan(const Key('status-penjualan'));
      await tester.tap(find.text('Kasbon').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('nama-pembeli-toko')), 'xyz');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('saran-pembeli-budi')), findsNothing);
      await tester.enterText(find.byKey(const Key('nama-pembeli-toko')), 'Ud');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('saran-pembeli-budi')), findsOneWidget);
      expect(find.byKey(const Key('saran-pembeli-budiman')), findsOneWidget);
      expect(find.byKey(const Key('saran-pembeli-budiyono')), findsOneWidget);
      await tekan(const Key('saran-pembeli-budi'));
      final nama = tester
          .widget<TextField>(find.byKey(const Key('nama-pembeli-toko')))
          .controller!
          .text;
      expect(kunciNamaTagihan(nama), 'budi');
      expect(find.byKey(const Key('saran-pembeli-budi')), findsNothing);
      await tekan(const Key('simpan-penjualan'));
      await tunggu(
        () => find.byKey(const Key('simpan-penjualan')).evaluate().isEmpty,
      );
      final penjualan = (await helper.ambilSemuaPenjualan()).single;
      final tagihan = (await helper.ambilSemuaTransaksi()).singleWhere(
        (item) => item['id'] == penjualan['piutang_transaksi_id'],
      );
      expect(tagihan['nama_orang'], nama);
      expect(tagihan['judul'], 'Token');
      expect(tagihan['siklus_tagihan'], 0);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
