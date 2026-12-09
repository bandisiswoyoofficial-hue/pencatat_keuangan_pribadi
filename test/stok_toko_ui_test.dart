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
  testWidgets('katalog, restock dan formulir penjualan fisik', (tester) async {
    await tester.runAsync(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final direktori = await Directory.systemTemp.createTemp('stok_ui_');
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
      await helper.ubahSaldoAwalRekening(1, 1000);
      await helper.simpanProdukJualan(
        nama: 'Pulsa',
        hargaModal: 20,
        hargaJual: 30,
      );
      final kosong = await helper.simpanProdukJualan(
        nama: 'Kosong',
        hargaModal: 1,
        hargaJual: 2,
        isProdukFisik: true,
      );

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
        await tester.tap(finder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tunggu(
          () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
        );
        await tester.pumpAndSettle();
      }

      Future<void> isi(Key key, String nilai) async {
        final finder = find.byKey(key);
        await tester.ensureVisible(finder);
        await tester.enterText(finder, nilai);
        await tester.pump();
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
      await tekan(const Key('daftar-produk'));
      await tunggu(
        () => find.byKey(Key('stok-produk-$kosong')).evaluate().isNotEmpty,
      );
      expect(find.byType(BackButton), findsNothing);
      expect(find.text('Stok Habis: 0'), findsOneWidget);

      await tekan(const Key('tambah-produk'));
      await isi(const Key('nama-produk-katalog'), 'Buku');
      await isi(const Key('modal-produk-katalog'), '100');
      await isi(const Key('jual-produk-katalog'), '150');
      await tekan(const Key('jenis-produk-katalog'));
      await tester.tap(find.text('Fisik').last);
      await tester.pumpAndSettle();
      await isi(const Key('stok-awal-produk'), '');
      await tekan(const Key('simpan-produk'));
      expect(find.text('Jenis produk atau stok tidak valid.'), findsOneWidget);
      await isi(const Key('stok-awal-produk'), '0');
      await tekan(const Key('simpan-produk'));
      await tunggu(
        () => find.byKey(const Key('simpan-produk')).evaluate().isEmpty,
      );
      await tunggu(() => find.text('Buku').evaluate().isNotEmpty);
      final id =
          (await helper.ambilSemuaProdukJualan()).singleWhere(
                (p) => p['nama'] == 'Buku',
              )['id']
              as int;
      expect(find.byKey(Key('stok-produk-$id')), findsOneWidget);

      await tekan(Key('restock-produk-$id'));
      await tunggu(
        () => find.byKey(const Key('jumlah-restock')).evaluate().isNotEmpty,
      );
      await isi(const Key('jumlah-restock'), '0');
      await tekan(const Key('simpan-restock'));
      expect(find.text('Data penambahan stok tidak valid.'), findsOneWidget);
      await isi(const Key('jumlah-restock'), '2');
      await tekan(const Key('simpan-restock'));
      await tunggu(
        () => find.byKey(const Key('simpan-restock')).evaluate().isEmpty,
      );
      await tunggu(() => find.text('Sisa stok: 2').evaluate().isNotEmpty);

      await tekan(Key('restock-produk-$id'));
      await tunggu(
        () => find.byKey(const Key('jumlah-restock')).evaluate().isNotEmpty,
      );
      await isi(const Key('jumlah-restock'), '2');
      await tekan(const Key('catat-pengeluaran-restock'));
      await tekan(const Key('simpan-restock'));
      expect(find.text('Data penambahan stok tidak valid.'), findsOneWidget);
      await isi(const Key('biaya-restock'), '300');
      await tekan(const Key('simpan-restock'));
      await tunggu(
        () => find.byKey(const Key('simpan-restock')).evaluate().isEmpty,
      );
      await tunggu(() => find.text('Sisa stok: 4').evaluate().isNotEmpty);
      expect((await helper.ambilSemuaRekening()).single['saldo'], 700);
      expect((await helper.ambilSemuaTransaksi()).single['nominal'], 300);
      await tekan(Key('ubah-produk-$id'));
      expect(find.byKey(const Key('stok-awal-produk')), findsNothing);
      await isi(const Key('jual-produk-katalog'), '160');
      await tekan(const Key('simpan-produk'));
      await tunggu(
        () => find.byKey(const Key('simpan-produk')).evaluate().isEmpty,
      );
      expect(
        (await helper.ambilSemuaProdukJualan()).singleWhere(
          (p) => p['id'] == id,
        )['stok'],
        4,
      );

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tunggu(
        () =>
            tester
                .widget<FloatingActionButton>(find.byType(FloatingActionButton))
                .onPressed !=
            null,
      );
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await isi(const Key('nama-produk-penjualan'), 'Kos');
      expect(find.textContaining('Stok Habis: 0'), findsOneWidget);
      await tekan(Key('saran-produk-$kosong'));
      expect(find.byKey(const Key('rekening-modal-toko')), findsNothing);
      expect(find.byKey(const Key('potong-rekening-modal')), findsNothing);
      await tekan(const Key('simpan-penjualan'));
      expect(find.text('Stok produk tidak mencukupi.'), findsOneWidget);
      await isi(const Key('nama-produk-penjualan'), 'Pulsa');
      expect(find.byKey(const Key('rekening-modal-toko')), findsOneWidget);
      expect(
        tester
            .widget<SwitchListTile>(
              find.byKey(const Key('potong-rekening-modal')),
            )
            .value,
        isTrue,
      );
      await isi(const Key('nama-produk-penjualan'), 'Buk');
      expect(find.textContaining('Sisa stok: 4'), findsOneWidget);
      await tekan(Key('saran-produk-$id'));
      expect(find.byKey(const Key('rekening-modal-toko')), findsNothing);
      expect(find.byKey(const Key('potong-rekening-modal')), findsNothing);
      await isi(const Key('jumlah-penjualan'), '0');
      await tekan(const Key('simpan-penjualan'));
      expect(find.text('Isi data penjualan yang valid.'), findsOneWidget);
      await isi(const Key('jumlah-penjualan'), '5');
      expect(find.text('Total Modal: Rp 500'), findsOneWidget);
      expect(find.text('Total Jual: Rp 800'), findsOneWidget);
      await tekan(const Key('simpan-penjualan'));
      expect(find.text('Stok produk tidak mencukupi.'), findsOneWidget);
      expect(await helper.ambilSemuaPenjualan(), isEmpty);
      await isi(const Key('jumlah-penjualan'), '3');
      await tekan(const Key('simpan-penjualan'));
      await tunggu(
        () => find.byKey(const Key('simpan-penjualan')).evaluate().isEmpty,
      );
      final sale = (await helper.ambilSemuaPenjualan()).single;
      expect(sale['qty'], 3);
      expect(sale['harga_modal'], 300);
      expect(sale['harga_jual'], 480);
      expect(sale['potong_rekening_modal'], 0);
      expect((await helper.ambilSemuaRekening()).single['saldo'], 1180);
      expect(
        (await helper.ambilSemuaProdukJualan()).singleWhere(
          (p) => p['id'] == id,
        )['stok'],
        1,
      );
      await tunggu(
        () => find.byKey(Key('penjualan-${sale['id']}')).evaluate().isNotEmpty,
      );
      await tunggu(
        () => find
            .byKey(const Key('selesai-setelah-simpan'))
            .evaluate()
            .isNotEmpty,
      );
      await tekan(const Key('selesai-setelah-simpan'));
      await tekan(Key('penjualan-${sale['id']}'));
      await tekan(Key('ubah-penjualan-${sale['id']}'));
      expect(find.text('Sisa stok: 4'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('jumlah-penjualan')))
            .controller!
            .text,
        '3',
      );
      await isi(const Key('jumlah-penjualan'), '4');
      await tekan(const Key('simpan-penjualan'));
      await tunggu(
        () => find.byKey(const Key('simpan-penjualan')).evaluate().isEmpty,
      );
      final diedit = (await helper.ambilSemuaPenjualan()).single;
      expect(diedit['qty'], 4);
      expect(diedit['harga_modal'], 400);
      expect(diedit['harga_jual'], 640);
      expect(diedit['potong_rekening_modal'], 0);
      expect((await helper.ambilSemuaRekening()).single['saldo'], 1340);
      expect(
        (await helper.ambilSemuaProdukJualan()).singleWhere(
          (p) => p['id'] == id,
        )['stok'],
        0,
      );
      await tunggu(
        () => find.byKey(Key('penjualan-${sale['id']}')).evaluate().isNotEmpty,
      );
      await tunggu(
        () => find
            .byKey(const Key('selesai-setelah-simpan'))
            .evaluate()
            .isNotEmpty,
      );
      await tekan(const Key('selesai-setelah-simpan'));
      await tekan(const Key('daftar-produk'));
      await tunggu(
        () => find.byKey(Key('ubah-produk-$id')).evaluate().isNotEmpty,
      );
      await tekan(Key('ubah-produk-$id'));
      await tekan(const Key('jenis-produk-katalog'));
      await tester.tap(find.text('Digital / Non-Fisik').last);
      await tester.pumpAndSettle();
      await tekan(const Key('simpan-produk'));
      await tunggu(
        () => find
            .text(
              'Jenis produk tidak dapat diubah selama penjualan masih dapat dibatalkan.',
            )
            .evaluate()
            .isNotEmpty,
      );
      expect(
        find.text(
          'Jenis produk tidak dapat diubah selama penjualan masih dapat dibatalkan.',
        ),
        findsOneWidget,
      );
      expect(
        (await helper.ambilSemuaProdukJualan()).singleWhere(
          (p) => p['id'] == id,
        )['is_produk_fisik'],
        1,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
