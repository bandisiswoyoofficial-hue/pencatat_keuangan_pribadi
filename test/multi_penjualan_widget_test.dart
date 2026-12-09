import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/services/app_security.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:pencatat_keuangan_pribadi/main.dart';
import 'package:pencatat_keuangan_pribadi/screens/struk_toko.dart';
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
  testWidgets(
    'daftar, simpan cepat dan pilihan riwayat menghasilkan struk gabungan',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() async {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
        final folder = await Directory.systemTemp.createTemp('multi_toko_ui_');
        await databaseFactory.setDatabasesPath(folder.path);
        SharedPreferences.setMockInitialValues({kunciModeToko: true});
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        final helper = DBHelper();
        final db = await helper.database;
        await helper.simpanProdukJualan(
          nama: 'Buku',
          hargaModal: 10,
          hargaJual: 20,
          isProdukFisik: true,
          stok: 7,
        );
        await helper.simpanProdukJualan(
          nama: 'Pulsa',
          hargaModal: 30,
          hargaJual: 50,
        );
        addTearDown(() async {
          debugDefaultTargetPlatformOverride = null;
          await db.close();
          await folder.delete(recursive: true);
        });

        Future<void> tunggu(bool Function() kondisi) async {
          for (var i = 0; i < 200; i++) {
            if (kondisi()) return;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            await tester.pump(const Duration(milliseconds: 20));
          }
          fail('Perubahan UI tidak selesai.');
        }

        Future<void> tekan(Key key) async {
          final finder = find.byKey(key);
          await tester.ensureVisible(finder);
          await tester.pump();
          await tunggu(
            () =>
                find.byType(CircularProgressIndicator).evaluate().isEmpty &&
                find.byType(LinearProgressIndicator).evaluate().isEmpty,
          );
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pump();
          await tunggu(
            () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
          );
          await tester.pumpAndSettle();
        }

        Future<void> isiProduk(String nama, String modal, String jual) async {
          for (final entry in {
            const Key('nama-produk-penjualan'): nama,
            const Key('harga-modal-toko'): modal,
            const Key('harga-jual-toko'): jual,
          }.entries) {
            await tester.ensureVisible(find.byKey(entry.key));
            await tester.enterText(find.byKey(entry.key), entry.value);
            await tester.pump();
          }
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
          () => find.byKey(const Key('daftar-produk')).evaluate().isNotEmpty,
        );
        await tunggu(
          () =>
              tester
                  .widget<FloatingActionButton>(
                    find.byType(FloatingActionButton),
                  )
                  .onPressed !=
              null,
        );
        await tunggu(
          () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('jumlah-penjualan')), findsNothing);
        expect(find.byKey(const Key('sn-penjualan')), findsNothing);
        await isiProduk('Buku', '10', '20');
        await tunggu(
          () => find.byKey(const Key('jumlah-penjualan')).evaluate().isNotEmpty,
        );
        expect(find.byKey(const Key('jumlah-penjualan')), findsOneWidget);
        expect(find.byKey(const Key('rekening-modal-toko')), findsNothing);
        await tester.ensureVisible(find.byKey(const Key('jumlah-penjualan')));
        await tester.enterText(find.byKey(const Key('jumlah-penjualan')), '5');
        await tester.pump();
        expect(find.text('Total Jual: Rp 100'), findsOneWidget);
        await tekan(const Key('gunakan-sn-penjualan'));
        await tester.ensureVisible(find.byKey(const Key('sn-penjualan')));
        await tester.enterText(
          find.byKey(const Key('sn-penjualan')),
          'BUKU-123',
        );
        await tester.pump();
        await tekan(const Key('tambah-ke-daftar-penjualan'));
        expect(find.byKey(const Key('sn-penjualan')), findsNothing);
        expect(
          tester
              .widget<CheckboxListTile>(
                find.byKey(const Key('gunakan-sn-penjualan')),
              )
              .value,
          isFalse,
        );
        await isiProduk('Hapus', '5', '7');
        await tekan(const Key('tambah-ke-daftar-penjualan'));
        await isiProduk('Buku', '10', '20');
        expect(find.byKey(const Key('rekening-modal-toko')), findsOneWidget);
        await tekan(const Key('hapus-item-daftar-penjualan-1'));
        expect(find.byKey(const Key('rekening-modal-toko')), findsNothing);
        await isiProduk('Pulsa', '30', '50');
        expect(find.byKey(const Key('jumlah-penjualan')), findsNothing);
        expect(find.byKey(const Key('rekening-modal-toko')), findsOneWidget);
        await tekan(const Key('gunakan-sn-penjualan'));
        await tester.ensureVisible(find.byKey(const Key('sn-penjualan')));
        await tester.enterText(
          find.byKey(const Key('sn-penjualan')),
          'DIABAIKAN',
        );
        await tekan(const Key('gunakan-sn-penjualan'));
        await tekan(const Key('simpan-penjualan'));
        await tunggu(
          () => find
              .byKey(const Key('buka-struk-setelah-simpan'))
              .evaluate()
              .isNotEmpty,
        );
        await tekan(const Key('buka-struk-setelah-simpan'));
        expect(find.text('Buku'), findsOneWidget);
        expect(find.text('Pulsa'), findsOneWidget);
        expect(find.text('Rp150'), findsOneWidget);
        expect(find.text('BUKU-123'), findsOneWidget);
        expect(find.text('DIABAIKAN'), findsNothing);
        expect(find.byKey(const Key('gunakan-sn-penjualan')), findsNothing);
        expect(find.byType(BackButton), findsNothing);
        final penjualan = await helper.ambilSemuaPenjualan();
        expect(penjualan.length, 2);
        expect(
          penjualan.singleWhere((item) => item['produk'] == 'Buku')['sn'],
          'BUKU-123',
        );
        expect(
          penjualan.singleWhere((item) => item['produk'] == 'Pulsa')['sn'],
          isNull,
        );
        expect(
          penjualan.singleWhere((item) => item['produk'] == 'Buku')['qty'],
          5,
        );
        expect(
          (await helper.ambilSemuaProdukJualan()).singleWhere(
            (item) => item['nama'] == 'Buku',
          )['stok'],
          2,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        await tekan(const Key('pilih-banyak-penjualan'));
        expect(
          tester
              .widget<FilledButton>(
                find.byKey(const Key('struk-penjualan-terpilih')),
              )
              .onPressed,
          isNull,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('pilih-penjualan-1')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tekan(const Key('pilih-penjualan-1'));
        await tekan(const Key('pilih-penjualan-2'));
        await tester.scrollUntilVisible(
          find.byKey(const Key('struk-penjualan-terpilih')),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tekan(const Key('struk-penjualan-terpilih'));
        expect(find.text('#TRX-1'), findsNothing);
        expect(find.text('#TRX-2'), findsOneWidget);
        expect(find.text('Rp150'), findsOneWidget);
        expect(find.text('BUKU-123'), findsOneWidget);
        Navigator.of(tester.element(find.byKey(const Key('pengaturan-struk'))))
            .pop();
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('penjualan-1')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tekan(const Key('penjualan-1'));
        await tekan(const Key('ubah-penjualan-1'));
        expect(
          tester
              .widget<CheckboxListTile>(
                find.byKey(const Key('gunakan-sn-penjualan')),
              )
              .value,
          isTrue,
        );
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('sn-penjualan')))
              .controller!
              .text,
          'BUKU-123',
        );
        await tekan(const Key('gunakan-sn-penjualan'));
        expect(find.byKey(const Key('sn-penjualan')), findsNothing);
        await tekan(const Key('simpan-penjualan'));
        await tunggu(
          () => find
              .byKey(const Key('selesai-setelah-simpan'))
              .evaluate()
              .isNotEmpty,
        );
        await tekan(const Key('selesai-setelah-simpan'));
        expect(
          (await helper.ambilSemuaPenjualan()).singleWhere(
            (item) => item['id'] == 1,
          )['sn'],
          isNull,
        );
        await tekan(const Key('struk-penjualan-1'));
        expect(find.text('BUKU-123'), findsNothing);
        Navigator.of(tester.element(find.byKey(const Key('pengaturan-struk'))))
            .pop();
        await tester.pumpAndSettle();

        await simpanOtomatisBukaStruk(true);
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        await isiProduk('A', '1', '3');
        expect(find.byKey(const Key('jumlah-penjualan')), findsNothing);
        await tekan(const Key('tambah-ke-daftar-penjualan'));
        await isiProduk('B', '2', '4');
        await tekan(const Key('tambah-ke-daftar-penjualan'));
        await tekan(const Key('simpan-penjualan'));
        await tunggu(
          () => find.byKey(const Key('kertas-struk')).evaluate().isNotEmpty,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('buka-struk-setelah-simpan')),
          findsNothing,
        );
        expect(find.text('A'), findsOneWidget);
        expect(find.text('B'), findsOneWidget);
        expect(find.text('Rp7'), findsOneWidget);
        final semuaPenjualan = await helper.ambilSemuaPenjualan();
        expect(semuaPenjualan.length, 4);
        expect(
          semuaPenjualan.singleWhere((item) => item['produk'] == 'A')['qty'],
          1,
        );
        debugDefaultTargetPlatformOverride = null;
      });
    },
  );
}
