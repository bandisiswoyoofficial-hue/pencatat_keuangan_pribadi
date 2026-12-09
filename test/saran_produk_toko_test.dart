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
  testWidgets('saran produk dibatasi, diurutkan dan dapat digulir', (
    tester,
  ) async {
    await tester.runAsync(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final direktori = await Directory.systemTemp.createTemp('produk_toko_');
      await databaseFactory.setDatabasesPath(direktori.path);
      SharedPreferences.setMockInitialValues({kunciModeToko: true});
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final helper = DBHelper();
      final db = await helper.database;
      addTearDown(() async {
        debugDefaultTargetPlatformOverride = null;
        await db.close();
        await direktori.delete(recursive: true);
      });

      final awalan = <int>[];
      final tengah = <int>[];
      for (var i = 0; i < 75; i++) {
        final nomor = i.toString().padLeft(2, '0');
        tengah.add(
          await helper.simpanProdukJualan(
            nama: '0 Alfa $nomor',
            hargaModal: 100 + i,
            hargaJual: 200 + i,
          ),
        );
        if (i < 25) {
          awalan.add(
            await helper.simpanProdukJualan(
              nama: 'Alfa $nomor',
              hargaModal: 300 + i,
              hargaJual: 400 + i,
            ),
          );
        }
      }

      Future<void> tunggu(bool Function() kondisi) async {
        for (var i = 0; i < 150; i++) {
          if (kondisi()) return;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
        fail('Katalog produk tidak selesai dimuat.');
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
      await tester.tap(find.byKey(const Key('daftar-produk')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tunggu(() => find.text('0 Alfa 00').evaluate().isNotEmpty);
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

      final nama = find.byKey(const Key('nama-produk-penjualan'));
      final daftar = find.descendant(
        of: find.byKey(const Key('batas-saran-produk')),
        matching: find.byType(ListView),
      );
      await tester.enterText(nama, ' aLfA ');
      await tester.pumpAndSettle();
      expect(tester.getSize(daftar).height, lessThanOrEqualTo(180));
      expect(tester.getSize(daftar).height, greaterThan(0));
      expect(
        tester.getBottomLeft(find.byKey(const Key('harga-jual-toko'))).dy,
        lessThanOrEqualTo(tester.view.physicalSize.height),
      );
      final list = tester.widget<ListView>(daftar);
      expect(list.childrenDelegate.estimatedChildCount, 20);
      final delegate = list.childrenDelegate as SliverChildBuilderDelegate;
      final context = tester.element(daftar);
      for (var i = 0; i < 20; i++) {
        final item = delegate.builder(context, i) as ListTile;
        expect(item.key, ValueKey('saran-produk-${awalan[i]}'));
      }

      final scrollable = find.descendant(
        of: daftar,
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.byKey(Key('saran-produk-${awalan[19]}')),
        150,
        scrollable: scrollable,
      );
      expect(find.byKey(Key('saran-produk-${awalan[19]}')), findsOneWidget);
      expect(find.byKey(Key('saran-produk-${awalan[20]}')), findsNothing);

      await tester.enterText(nama, 'ALFA 2');
      await tester.pumpAndSettle();
      final hasilCampuran = tester.widget<ListView>(daftar);
      expect(hasilCampuran.childrenDelegate.estimatedChildCount, 15);
      final campuran =
          hasilCampuran.childrenDelegate as SliverChildBuilderDelegate;
      final daftarContext = tester.element(daftar);
      for (var i = 0; i < 5; i++) {
        expect(
          (campuran.builder(daftarContext, i) as ListTile).key,
          ValueKey('saran-produk-${awalan[20 + i]}'),
        );
      }
      expect(
        (campuran.builder(daftarContext, 5) as ListTile).key,
        ValueKey('saran-produk-${tengah[20]}'),
      );
      tester.view.physicalSize = const Size(320, 700);
      await tester.pumpAndSettle();
      expect(tester.getSize(daftar).height, lessThanOrEqualTo(180));
      for (final key in ['harga-modal-toko', 'harga-jual-toko']) {
        final field = find.byKey(Key(key));
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        expect(field.hitTestable(), findsOneWidget);
      }
      await tester.ensureVisible(daftar);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(Key('saran-produk-${tengah[20]}')),
        100,
        scrollable: scrollable,
      );
      await tester.tap(find.byKey(Key('saran-produk-${tengah[20]}')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(nama).controller!.text, '0 Alfa 20');
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('harga-modal-toko')))
            .controller!
            .text,
        '120',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('harga-jual-toko')))
            .controller!
            .text,
        '220',
      );
      expect(daftar, findsNothing);

      await tester.enterText(nama, 'tidak ada');
      await tester.pumpAndSettle();
      expect(daftar, findsNothing);
      await tester.enterText(nama, '   ');
      await tester.pumpAndSettle();
      expect(daftar, findsNothing);

      await tester.enterText(nama, 'Alfa');
      await tester.pumpAndSettle();
      expect(daftar, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(nama, findsNothing);
      expect(await helper.ambilSemuaPenjualan(), isEmpty);
      expect(await helper.ambilSemuaProdukJualan(), hasLength(100));

      tester.view.physicalSize = const Size(800, 1200);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(nama).controller!.text, isEmpty);
      await tester.enterText(nama, 'Produk baru');
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(nama, findsNothing);
      expect(await helper.ambilSemuaPenjualan(), isEmpty);
      expect(await helper.ambilSemuaProdukJualan(), hasLength(100));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
