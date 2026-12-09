import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:pencatat_keuangan_pribadi/services/app_security.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:pencatat_keuangan_pribadi/constants/localization.dart' as lokal;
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
  testWidgets('edit penjualan mempertahankan qty dan rekap menghitung unit', (
    tester,
  ) async {
    await tester.runAsync(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final direktori = await Directory.systemTemp.createTemp('stok_widget_');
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
      await helper.simpanProdukJualan(
        nama: 'Buku',
        hargaModal: 100,
        hargaJual: 150,
        isProdukFisik: true,
        stok: 10,
      );
      await helper.tambahRekening('Rekening lain');
      final id = await helper.simpanPenjualan(
        produk: 'Buku',
        hargaModal: 100,
        hargaJual: 150,
        rekeningModalId: 1,
        rekeningTujuanId: 1,
        statusLunas: true,
        tanggal: DateFormat('yyyy-MM-dd').format(DateTime.now()),
        qty: 3,
        potongRekeningModal: true,
      );

      Future<void> tunggu(bool Function() kondisi) async {
        for (var i = 0; i < 150; i++) {
          if (kondisi()) return;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
        fail('Data penjualan tidak dimuat.');
      }

      Future<void> tekan(Key key) async {
        final finder = find.byKey(key);
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tunggu(
          () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
        );
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(
        AplikasiKeuangan(
          keamanan: AppSecurityService(penyimpanan: _PenyimpananPalsu()),
        ),
      );
      await tunggu(() => find.text('Toko').evaluate().isNotEmpty);
      await tester.tap(find.text('Toko').last);
      await tester.pump();
      await tunggu(
        () => find.byKey(Key('penjualan-$id')).evaluate().isNotEmpty,
      );
      await tester.pump(const Duration(milliseconds: 400));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await tunggu(
        () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
      );
      await tekan(Key('penjualan-$id'));
      await tekan(Key('ubah-penjualan-$id'));
      expect(find.byKey(const Key('rekening-modal-toko')), findsNothing);
      expect(find.byKey(const Key('potong-rekening-modal')), findsNothing);
      await tester.enterText(
        find.byKey(const Key('nama-produk-penjualan')),
        'Pulsa',
      );
      await tester.pumpAndSettle();
      await tekan(const Key('rekening-modal-toko'));
      await tester.tap(find.text('Rekening lain').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('nama-produk-penjualan')),
        'Buku',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rekening-modal-toko')), findsNothing);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('harga-modal-toko')))
            .controller!
            .text,
        '100',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('harga-jual-toko')))
            .controller!
            .text,
        '150',
      );
      await tester.enterText(find.byKey(const Key('harga-jual-toko')), '175');
      await (await SharedPreferences.getInstance()).setString(
        'otomatis_buka_struk_toko',
        'invalid',
      );
      await tekan(const Key('simpan-penjualan'));
      await tunggu(
        () => find.byKey(const Key('simpan-penjualan')).evaluate().isEmpty,
      );
      await tunggu(() => find.text('Rp 525').evaluate().isNotEmpty);
      await tunggu(
        () => find
            .byKey(const Key('selesai-setelah-simpan'))
            .evaluate()
            .isNotEmpty,
      );
      expect(
        find.text(
          'Pengaturan struk otomatis gagal dimuat. Pilih tindakan secara manual.',
        ),
        findsOneWidget,
      );
      await tekan(const Key('selesai-setelah-simpan'));
      final penjualan = (await helper.ambilSemuaPenjualan()).single;
      expect(penjualan['qty'], 3);
      expect(penjualan['harga_modal'], 300);
      expect(penjualan['harga_jual'], 525);
      expect(penjualan['potong_rekening_modal'], 1);
      expect(penjualan['rekening_modal_id'], 1);
      final rekening = await helper.ambilSemuaRekening();
      expect(rekening.singleWhere((r) => r['id'] == 1)['saldo'], 225);
      expect(
        rekening.singleWhere((r) => r['nama'] == 'Rekening lain')['saldo'],
        0,
      );
      expect((await helper.ambilSemuaProdukJualan()).single['stok'], 7);
      await tester.drag(find.byType(ListView).last, const Offset(0, 900));
      await tester.pumpAndSettle();
      await tekan(const Key('buka-rekap-toko'));
      await tekan(const Key('tab-produk-toko'));
      expect(
        tester
            .widget<lokal.Text>(
              find.byKey(const Key('rekap-toko-produk-0-jumlah')),
            )
            .data,
        '3',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
