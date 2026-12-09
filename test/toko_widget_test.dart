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
  testWidgets('toggle Toko, katalog, penjualan dan kasbon', (tester) async {
    await tester.runAsync(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final directory = await Directory.systemTemp.createTemp('toko_widget_');
      await databaseFactory.setDatabasesPath(directory.path);
      SharedPreferences.setMockInitialValues({});
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final helper = DBHelper();
      final db = await helper.database;
      final keamanan = AppSecurityService(penyimpanan: _PenyimpananPalsu());
      addTearDown(() async {
        debugDefaultTargetPlatformOverride = null;
        await db.close();
        await directory.delete(recursive: true);
      });

      Future<void> tunggu(bool Function() kondisi) async {
        for (var i = 0; i < 150; i++) {
          if (kondisi()) return;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
        fail('Perubahan Toko tidak selesai.');
      }

      Future<void> tungguKatalogDimuat() async {
        await tunggu(
          () =>
              tester
                  .widget<FloatingActionButton>(
                    find.byType(FloatingActionButton),
                  )
                  .onPressed !=
              null,
        );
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

      await tester.pumpWidget(AplikasiKeuangan(keamanan: keamanan));
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
        hasLength(4),
      );
      await tekan(const Key('menu-pengguna'));
      expect(
        tester.widget<SwitchListTile>(find.byKey(const Key('mode-toko'))).value,
        isFalse,
      );
      await tekan(const Key('mode-toko'));
      await tunggu(
        () => tester
            .widget<SwitchListTile>(find.byKey(const Key('mode-toko')))
            .value,
      );
      expect(
        (await SharedPreferences.getInstance()).getBool(kunciModeToko),
        isTrue,
      );
      Navigator.of(tester.element(find.byKey(const Key('mode-toko')))).pop();
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
        hasLength(5),
      );
      await tester.tap(find.text('Toko').last);
      await tester.pumpAndSettle();

      await helper.simpanProdukJualan(
        nama: 'Token Listrik',
        hargaModal: 20,
        hargaJual: 25,
      );
      await tekan(const Key('daftar-produk'));
      await tunggu(() => find.text('Token Listrik').evaluate().isNotEmpty);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Daftar Produk'), findsOneWidget);
      expect(find.byKey(const Key('cari-produk')), findsOneWidget);
      await tekan(const Key('tambah-produk'));
      await tester.enterText(
        find.byKey(const Key('nama-produk-katalog')),
        'Batal',
      );
      await tester.tap(find.text('Batal').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('nama-produk-katalog')), findsNothing);
      await tekan(const Key('tambah-produk'));
      await tester.enterText(
        find.byKey(const Key('nama-produk-katalog')),
        'Pulsa Elektrik',
      );
      await tester.enterText(
        find.byKey(const Key('modal-produk-katalog')),
        '100',
      );
      await tester.enterText(
        find.byKey(const Key('jual-produk-katalog')),
        '150',
      );
      await tekan(const Key('simpan-produk'));
      await tunggu(
        () => find.byKey(const Key('simpan-produk')).evaluate().isEmpty,
      );
      await tunggu(() => find.text('Pulsa Elektrik').evaluate().isNotEmpty);
      await tester.pumpAndSettle();
      final semuaProduk = await helper.ambilSemuaProdukJualan();
      final produk = semuaProduk.singleWhere(
        (item) => item['nama'] == 'Pulsa Elektrik',
      );
      final produkId = produk['id'] as int;
      final tokenId =
          semuaProduk.singleWhere(
                (item) => item['nama'] == 'Token Listrik',
              )['id']
              as int;
      expect(
        find.text('Harga Modal: Rp 100\nHarga Jual: Rp 150'),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('cari-produk')), 'ELEK');
      await tester.pump();
      expect(find.byKey(Key('produk-$produkId')), findsOneWidget);
      expect(find.byKey(Key('produk-$tokenId')), findsNothing);
      await tester.enterText(find.byKey(const Key('cari-produk')), 'xyz');
      await tester.pump();
      expect(find.text('Produk tidak ditemukan.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('cari-produk')), '');
      await tester.pump();
      await tekan(Key('hapus-produk-$tokenId'));
      await tekan(const Key('konfirmasi-hapus-produk'));
      await tunggu(() => find.byKey(Key('produk-$tokenId')).evaluate().isEmpty);
      Navigator.of(tester.element(find.byKey(const Key('cari-produk')))).pop();
      await tester.pumpAndSettle();
      await tungguKatalogDimuat();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('nama-produk-penjualan')),
        'ELEK',
      );
      await tester.pumpAndSettle();
      await tekan(Key('saran-produk-$produkId'));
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
      await tekan(const Key('simpan-penjualan'));
      await tunggu(
        () => find.byKey(const Key('simpan-penjualan')).evaluate().isEmpty,
      );
      await tunggu(
        () => find.byKey(const Key('penjualan-1')).evaluate().isNotEmpty,
      );
      await tunggu(
        () => find
            .byKey(const Key('buka-struk-setelah-simpan'))
            .evaluate()
            .isNotEmpty,
      );
      await tester.tap(find.byKey(const Key('buka-struk-setelah-simpan')));
      await tester.pumpAndSettle();
      expect(find.text('Pratinjau Struk'), findsOneWidget);
      expect(find.text('Pulsa Elektrik'), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const Key('pengaturan-struk'))))
          .pop();
      await tester.pumpAndSettle();
      await tekan(const Key('struk-penjualan-1'));
      expect(find.text('Pratinjau Struk'), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const Key('pengaturan-struk'))))
          .pop();
      await tester.pumpAndSettle();
      expect(
        (await helper.ambilSemuaProdukJualan()).single['harga_jual_default'],
        175,
      );
      expect((await helper.ambilSemuaRekening()).single['saldo'], 75);
      final tanggalPenjualan = DateTime.parse(
        (await helper.ambilSemuaPenjualan()).single['tanggal'] as String,
      );
      final headerHari = find.byKey(
        const Key('header-ringkasan-toko-Hari ini'),
      );
      final headerBulan = find.byKey(
        const Key('header-ringkasan-toko-Bulan ini'),
      );
      final skema = Theme.of(tester.element(headerHari)).colorScheme;
      expect(
        tester.widget<Container>(headerHari).color,
        skema.primaryContainer,
      );
      expect(
        tester.widget<Container>(headerBulan).color,
        skema.secondaryContainer,
      );
      expect(
        tester
            .widget<lokal.Text>(find.byKey(const Key('tanggal-penjualan-1')))
            .data,
        DateFormat('dd', 'id').format(tanggalPenjualan),
      );
      expect(
        tester
            .widget<lokal.Text>(find.byKey(const Key('hari-penjualan-1')))
            .data,
        DateFormat('EEEE', 'id').format(tanggalPenjualan),
      );
      expect(
        tester
            .widget<lokal.Text>(
              find.byKey(const Key('bulan-tahun-penjualan-1')),
            )
            .data,
        DateFormat('MMM yyyy', 'id').format(tanggalPenjualan).toUpperCase(),
      );
      expect(
        tester.getSize(find.byKey(const Key('kotak-tanggal-penjualan-1'))),
        const Size(40, 40),
      );

      await tekan(const Key('menu-pengguna'));
      await tunggu(
        () =>
            tester
                .widget<SwitchListTile>(
                  find.byKey(const Key('otomatis-buka-struk')),
                )
                .onChanged !=
            null,
      );
      expect(
        tester
            .widget<SwitchListTile>(
              find.byKey(const Key('otomatis-buka-struk')),
            )
            .value,
        isFalse,
      );
      await tekan(const Key('otomatis-buka-struk'));
      await tunggu(
        () => tester
            .widget<SwitchListTile>(
              find.byKey(const Key('otomatis-buka-struk')),
            )
            .value,
      );
      expect(
        (await SharedPreferences.getInstance()).getBool(
          'otomatis_buka_struk_toko',
        ),
        isTrue,
      );
      Navigator.of(tester.element(find.byKey(const Key('otomatis-buka-struk'))))
          .pop();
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
      await tester.enterText(
        find.byKey(const Key('nama-pembeli-toko')),
        'Budi',
      );
      await tekan(const Key('simpan-ke-katalog'));
      await tekan(const Key('simpan-penjualan'));
      await tunggu(
        () => find.byKey(const Key('simpan-penjualan')).evaluate().isEmpty,
      );
      await tunggu(
        () => find.byKey(const Key('pengaturan-struk')).evaluate().isNotEmpty,
      );
      await tunggu(() => find.text('#TRX-2').evaluate().isNotEmpty);
      expect(find.text('#TRX-2'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('produk-struk'))).data,
        'Token',
      );
      expect(find.text('Budi'), findsOneWidget);
      expect(find.byKey(const Key('buka-struk-setelah-simpan')), findsNothing);
      Navigator.of(tester.element(find.byKey(const Key('pengaturan-struk'))))
          .pop();
      await tester.pumpAndSettle();
      await tunggu(
        () => find.byKey(const Key('penjualan-2')).evaluate().isNotEmpty,
      );
      expect(await helper.ambilSemuaProdukJualan(), hasLength(1));
      expect((await helper.ambilSemuaTransaksi()).single['pengaruhi_saldo'], 0);
      expect((await helper.ambilSemuaRekening()).single['saldo'], 45);
      expect(find.text('Rp 225'), findsNWidgets(2));
      expect(find.text('Rp 95'), findsNWidgets(2));

      await tekan(const Key('penjualan-1'));
      await tekan(const Key('ubah-penjualan-1'));
      await tester.enterText(find.byKey(const Key('harga-jual-toko')), '180');
      await tekan(const Key('simpan-penjualan'));
      await tunggu(
        () => find.byKey(const Key('simpan-penjualan')).evaluate().isEmpty,
      );
      await tunggu(
        () => find.byKey(const Key('pengaturan-struk')).evaluate().isNotEmpty,
      );
      await tunggu(() => find.text('#TRX-1').evaluate().isNotEmpty);
      expect(find.text('#TRX-1'), findsOneWidget);
      expect(find.text('Rp180'), findsWidgets);
      Navigator.of(tester.element(find.byKey(const Key('pengaturan-struk'))))
          .pop();
      await tester.pumpAndSettle();
      await tunggu(() => find.text('Rp 230').evaluate().length == 2);
      expect((await helper.ambilSemuaRekening()).single['saldo'], 50);

      await tekan(const Key('menu-pengguna'));
      await tunggu(
        () => tester
            .widget<SwitchListTile>(
              find.byKey(const Key('otomatis-buka-struk')),
            )
            .value,
      );
      await tekan(const Key('otomatis-buka-struk'));
      await tunggu(
        () => !tester
            .widget<SwitchListTile>(
              find.byKey(const Key('otomatis-buka-struk')),
            )
            .value,
      );
      Navigator.of(tester.element(find.byKey(const Key('otomatis-buka-struk'))))
          .pop();
      await tester.pumpAndSettle();

      await tekan(const Key('daftar-produk'));
      await tekan(Key('ubah-produk-$produkId'));
      await tester.enterText(
        find.byKey(const Key('jual-produk-katalog')),
        '200',
      );
      await tekan(const Key('simpan-produk'));
      await tunggu(
        () => find.byKey(const Key('simpan-produk')).evaluate().isEmpty,
      );
      await tunggu(() => find.textContaining('200').evaluate().isNotEmpty);
      expect(
        (await helper.ambilSemuaProdukJualan()).single['harga_jual_default'],
        200,
      );
      Navigator.of(tester.element(find.byKey(const Key('cari-produk')))).pop();
      await tester.pumpAndSettle();
      await tungguKatalogDimuat();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('nama-produk-penjualan')),
        'ELEK',
      );
      await tunggu(
        () => find.byKey(Key('saran-produk-$produkId')).evaluate().isNotEmpty,
      );
      await tekan(Key('saran-produk-$produkId'));
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('harga-jual-toko')))
            .controller!
            .text,
        '200',
      );
      Navigator.of(
        tester.element(find.byKey(const Key('nama-produk-penjualan'))),
      ).pop();
      await tester.pumpAndSettle();
      await tekan(const Key('daftar-produk'));
      await tunggu(
        () => find.byKey(Key('hapus-produk-$produkId')).evaluate().isNotEmpty,
      );
      await tekan(Key('hapus-produk-$produkId'));
      await tekan(const Key('konfirmasi-hapus-produk'));
      await tunggu(
        () => find.byKey(Key('produk-$produkId')).evaluate().isEmpty,
      );
      expect(await helper.ambilSemuaProdukJualan(), isEmpty);
      expect(await helper.ambilSemuaPenjualan(), hasLength(2));
      Navigator.of(tester.element(find.byKey(const Key('cari-produk')))).pop();
      await tester.pumpAndSettle();
      await tungguKatalogDimuat();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('nama-produk-penjualan')),
        'ELEK',
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(Key('saran-produk-$produkId')), findsNothing);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      Navigator.of(
        tester.element(find.byKey(const Key('nama-produk-penjualan'))),
      ).pop();
      await tester.pumpAndSettle();

      await tekan(const Key('menu-pengguna'));
      await tekan(const Key('mode-toko'));
      await tunggu(
        () => !tester
            .widget<SwitchListTile>(find.byKey(const Key('mode-toko')))
            .value,
      );
      Navigator.of(tester.element(find.byKey(const Key('mode-toko')))).pop();
      await tester.pumpAndSettle();
      final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(nav.destinations, hasLength(4));
      expect(nav.selectedIndex, 0);
      expect(await helper.ambilSemuaPenjualan(), hasLength(2));
      expect(
        (await SharedPreferences.getInstance()).getBool(kunciModeToko),
        isFalse,
      );

      await tekan(const Key('menu-pengguna'));
      await tekan(const Key('mode-toko'));
      await tunggu(
        () => tester
            .widget<SwitchListTile>(find.byKey(const Key('mode-toko')))
            .value,
      );
      Navigator.of(tester.element(find.byKey(const Key('mode-toko')))).pop();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 300));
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
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(AplikasiKeuangan(keamanan: keamanan));
      await tunggu(() => find.text('Shop').evaluate().isNotEmpty);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
        hasLength(5),
      );
      await tester.tap(find.text('Shop').last);
      await tester.pumpAndSettle();
      expect(find.text('Sales history'), findsOneWidget);
      final skemaGelap = Theme.of(tester.element(headerHari)).colorScheme;
      expect(skemaGelap.brightness, Brightness.dark);
      expect(
        tester.widget<Container>(headerHari).color,
        skemaGelap.primaryContainer,
      );
      expect(
        tester.widget<Container>(headerBulan).color,
        skemaGelap.secondaryContainer,
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -160));
      await tester.pumpAndSettle();
      await tekan(const Key('daftar-produk'));
      await tunggu(() => find.text('No products yet.').evaluate().isNotEmpty);
      expect(find.widgetWithText(AppBar, 'Product list'), findsOneWidget);
      expect(find.text('Search products'), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const Key('cari-produk')))).pop();
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.byKey(const Key('penjualan-2')),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        tester
            .widget<lokal.Text>(find.byKey(const Key('hari-penjualan-2')))
            .data,
        DateFormat('EEEE', 'en').format(tanggalPenjualan),
      );
      await tekan(const Key('penjualan-2'));
      await tekan(const Key('hapus-penjualan-2'));
      await tekan(const Key('konfirmasi-hapus-penjualan'));
      await tunggu(
        () => find.byKey(const Key('penjualan-2')).evaluate().isEmpty,
      );
      expect(await helper.ambilSemuaTransaksi(), isEmpty);
      expect((await helper.ambilSemuaRekening()).single['saldo'], 80);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
