import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:pencatat_keuangan_pribadi/services/app_security.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:pencatat_keuangan_pribadi/constants/localization.dart' as lokal;
import 'package:pencatat_keuangan_pribadi/main.dart';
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
  testWidgets('rekap Toko menghitung periode, grafik dan peringkat produk', (
    tester,
  ) async {
    await tester.runAsync(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final directory = await Directory.systemTemp.createTemp('rekap_toko_');
      await databaseFactory.setDatabasesPath(directory.path);
      SharedPreferences.setMockInitialValues({'mode_toko': true});
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final helper = DBHelper();
      final db = await helper.database;
      addTearDown(() async {
        debugDefaultTargetPlatformOverride = null;
        await db.close();
        await directory.delete(recursive: true);
      });

      final now = DateTime.now();
      final awalBulan = DateTime(now.year, now.month);
      final bulanLalu = DateTime(now.year, now.month - 1);
      final tahunLalu = DateTime(now.year - 1, now.month, 1);
      final format = DateFormat('yyyy-MM-dd');
      Future<void> tambah(
        String nama,
        int modal,
        int jual,
        DateTime tanggal, {
        bool lunas = true,
      }) => helper.simpanPenjualan(
        produk: nama,
        hargaModal: modal,
        hargaJual: jual,
        rekeningModalId: 1,
        rekeningTujuanId: lunas ? 1 : null,
        namaPembeli: lunas ? null : 'Budi',
        statusLunas: lunas,
        tanggal: format.format(tanggal),
      );

      await tambah('Pulsa', 100, 150, awalBulan);
      await tambah('PULSA', 100, 120, awalBulan, lunas: false);
      await tambah('Token', 300, 200, DateTime(now.year, now.month, 2));
      await tambah('Lain', 1000, 1200, bulanLalu);
      await tambah('Lama', 100, 110, tahunLalu);
      await helper.aturTagihanDitandaiLunas(
        transaksiId: (await helper.ambilSemuaTransaksi()).single['id'] as int,
        ditandaiLunas: true,
      );

      Future<void> tunggu(bool Function() kondisi) async {
        for (var i = 0; i < 150; i++) {
          if (kondisi()) return;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
        fail('Rekap Toko tidak selesai dimuat.');
      }

      String nilai(String key) =>
          tester.widget<lokal.Text>(find.byKey(Key(key))).data;

      Future<void> pilihMode(String label) async {
        final pemilih = find.byKey(const Key('mode-rekap-toko'));
        await tester.ensureVisible(pemilih);
        await tester.tap(pemilih);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(
        AplikasiKeuangan(
          keamanan: AppSecurityService(penyimpanan: _PenyimpananPalsu()),
        ),
      );
      await tunggu(() => find.text('Toko').evaluate().isNotEmpty);
      await tester.tap(find.text('Toko').last);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const Key('buka-rekap-toko')));
      await tester.pump(const Duration(milliseconds: 400));
      await tunggu(
        () =>
            find.byKey(const Key('rekap-toko-jumlah')).evaluate().isNotEmpty &&
            nilai('rekap-toko-jumlah') == '3',
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('halaman-rekap-toko')), findsOneWidget);
      expect(nilai('rekap-toko-omzet'), 'Rp 470');
      expect(nilai('rekap-toko-modal'), 'Rp 500');
      expect(nilai('rekap-toko-laba'), '-Rp 30');
      expect(nilai('rekap-toko-lunas'), 'Rp 350');
      expect(nilai('rekap-toko-kasbon'), 'Rp 120');
      expect(nilai('rekap-toko-rata-laba'), '-Rp 15');
      expect(
        nilai('rekap-toko-grafik-${awalBulan.toIso8601String()}-Omzet'),
        'Rp 270',
      );
      expect(
        nilai(
          'rekap-toko-grafik-${DateTime(now.year, now.month, 2).toIso8601String()}-Laba Bersih',
        ),
        '-Rp 100',
      );

      await tester.tap(find.byKey(const Key('tab-produk-toko')));
      await tester.pumpAndSettle();
      expect(find.text('1. PULSA'), findsOneWidget);
      expect(nilai('rekap-toko-produk-0-jumlah'), '2');
      expect(nilai('rekap-toko-produk-0-laba'), 'Rp 70');
      expect(find.text('2. Token'), findsOneWidget);
      expect(nilai('rekap-toko-produk-1-jumlah'), '1');
      expect(nilai('rekap-toko-produk-1-laba'), '-Rp 100');
      final batangToken = find.descendant(
        of: find.byKey(const Key('peringkat-produk-1')),
        matching: find.byType(LinearProgressIndicator),
      );
      expect(tester.widget<LinearProgressIndicator>(batangToken).value, 0.5);

      await tester.tap(find.byKey(const Key('tab-grafik-toko')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rekap-toko-periode-sebelumnya')));
      await tester.pumpAndSettle();
      expect(nilai('rekap-toko-omzet'), 'Rp 1.200');
      expect(nilai('rekap-toko-jumlah'), '1');
      await tester.tap(find.byKey(const Key('rekap-toko-periode-berikutnya')));
      await tester.pumpAndSettle();
      expect(nilai('rekap-toko-omzet'), 'Rp 470');

      await pilihMode('Tahunan');
      final totalTahun = bulanLalu.year == now.year ? 'Rp 1.670' : 'Rp 470';
      expect(nilai('rekap-toko-omzet'), totalTahun);
      expect(
        nilai('rekap-toko-rata-laba'),
        bulanLalu.year == now.year ? 'Rp 57' : '-Rp 15',
      );
      expect(
        nilai('rekap-toko-grafik-${awalBulan.toIso8601String()}-Omzet'),
        'Rp 470',
      );
      await tester.tap(find.byKey(const Key('rekap-toko-periode-sebelumnya')));
      await tester.pumpAndSettle();
      expect(
        nilai('rekap-toko-omzet'),
        bulanLalu.year == now.year ? 'Rp 110' : 'Rp 1.310',
      );

      await pilihMode('Custom Rentang Tanggal');
      await tester.tap(find.byKey(const Key('pilih-periode-rekap-toko')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(2));
      final localizations = MaterialLocalizations.of(
        tester.element(fields.first),
      );
      final tanggalAwal = localizations.formatCompactDate(awalBulan);
      await tester.enterText(fields.first, tanggalAwal);
      await tester.enterText(fields.last, tanggalAwal);
      await tester.tap(find.text(localizations.okButtonLabel));
      await tester.pumpAndSettle();
      expect(nilai('rekap-toko-jumlah'), '2');
      expect(nilai('rekap-toko-omzet'), 'Rp 270');
      expect(nilai('rekap-toko-modal'), 'Rp 200');
      expect(nilai('rekap-toko-laba'), 'Rp 70');
      expect(nilai('rekap-toko-rata-laba'), 'Rp 70');
      await tester.tap(find.byKey(const Key('tab-produk-toko')));
      await tester.pumpAndSettle();
      expect(nilai('rekap-toko-produk-0-jumlah'), '2');
      expect(find.byKey(const Key('peringkat-produk-1')), findsNothing);
      await tester.tap(find.byKey(const Key('tab-grafik-toko')));
      await tester.pumpAndSettle();
      await pilihMode('Tahunan');
      await tester.tap(find.byKey(const Key('rekap-toko-periode-sebelumnya')));
      await tester.pumpAndSettle();
      expect(nilai('rekap-toko-jumlah'), '0');
      expect(nilai('rekap-toko-rata-laba'), 'Rp 0');
      expect(find.text('Belum ada data.'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await (await SharedPreferences.getInstance()).setString(
        'pengaturan_bahasa',
        'en',
      );
      await (await SharedPreferences.getInstance()).setString(
        'pengaturan_tema',
        'dark',
      );
      await (await SharedPreferences.getInstance()).setString(
        'pengaturan_ukuran_teks',
        'large',
      );
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        AplikasiKeuangan(
          keamanan: AppSecurityService(penyimpanan: _PenyimpananPalsu()),
        ),
      );
      await tunggu(() => find.text('Shop').evaluate().isNotEmpty);
      await tester.tap(find.text('Shop').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('buka-rekap-toko')));
      await tester.pumpAndSettle();
      await tunggu(
        () =>
            find.byKey(const Key('rekap-toko-jumlah')).evaluate().isNotEmpty &&
            nilai('rekap-toko-jumlah') == '3',
      );
      expect(find.text('Shop summary'), findsOneWidget);
      expect(find.text('Total revenue'), findsOneWidget);
      expect(find.text('Status at time of sale'), findsOneWidget);
      expect(find.text('Average profit per active day'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byKey(const Key('halaman-rekap-toko'))))
            .brightness,
        Brightness.dark,
      );
      await tester.tap(find.byKey(const Key('tab-produk-toko')));
      await tester.pumpAndSettle();
      expect(find.text('Product ranking'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
