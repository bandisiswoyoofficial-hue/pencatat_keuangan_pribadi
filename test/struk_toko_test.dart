import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:pencatat_keuangan_pribadi/screens/struk_toko.dart';
import 'package:pencatat_keuangan_pribadi/services/user_account_service.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> penjualan({int status = 1}) => {
  'id': 42,
  'produk': 'Token listrik',
  'qty': 3,
  'harga_jual': 75000,
  'harga_modal': 12345,
  'status_lunas': status,
  'nama_pembeli': status == 0 ? 'Dewi' : null,
  'tanggal': '2026-12-01',
  'dibuat_pada': '2026-12-01T04:30:00Z',
};

class _AkunStruk implements LayananAkunPengguna {
  _AkunStruk(this.profil);

  final ProfilPengguna? profil;

  @override
  bool get tersedia => true;
  @override
  Future<ProfilPengguna?> muatProfil() async => profil;
  @override
  Future<({String uid, String email})?> identitasGoogle() async =>
      profil == null ? null : (uid: profil!.uid, email: profil!.email);
  @override
  Future<void> keluar() => throw UnimplementedError();
  @override
  Future<ProfilPengguna?> masukDenganGoogle() => throw UnimplementedError();
  @override
  Future<ProfilPengguna> simpanProfil({
    required String uid,
    String? nama,
    String? nomorTelepon,
  }) => throw UnimplementedError();
}

class _PrinterPalsu implements PrinterBluetoothStruk {
  _PrinterPalsu(this.daftar);

  final List<BluetoothInfo> daftar;
  final List<String> koneksi = [];
  final List<List<int>> hasilCetak = [];
  final Set<String> gagal = {};

  @override
  bool get tersedia => true;
  @override
  Future<bool> get izin async => true;
  @override
  Future<bool> get aktif async => true;
  @override
  Future<List<BluetoothInfo>> get perangkat async => [...daftar];
  @override
  Future<bool> hubungkan(String mac) async {
    koneksi.add(mac);
    return !gagal.contains(mac);
  }

  @override
  Future<bool> cetak(List<int> bytes) async {
    hasilCetak.add(bytes);
    return true;
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('raster ESC/POS menggunakan 384 titik dan membagi struk panjang', () {
    final pixels = Uint8List(384 * 129 * 4)..fillRange(0, 384 * 129 * 4, 255);
    pixels[0] = 0;
    pixels[1] = 0;
    pixels[2] = 0;
    final bytes = rasterStrukEscPos(pixels, 384, 129);
    expect(bytes.sublist(0, 10), [27, 64, 29, 118, 48, 0, 48, 0, 128, 0]);
    expect(bytes[10], 0x80);
    expect(bytes[11], 0);
    final offsetStripKedua = 10 + 48 * 128;
    expect(bytes.sublist(offsetStripKedua, offsetStripKedua + 8), [
      29,
      118,
      48,
      0,
      48,
      0,
      1,
      0,
    ]);
    expect(bytes.length, offsetStripKedua + 8 + 48 + 3);
  });

  test('struk menolak daftar penjualan kosong', () {
    expect(() => HalamanStrukToko(daftarPenjualan: []), throwsArgumentError);
  });

  testWidgets(
    'printer dipilih, terhubung otomatis dan mengikuti ukuran kertas',
    (tester) async {
      final printer = _PrinterPalsu([
        BluetoothInfo(name: 'Printer 80', macAdress: 'AA:80'),
        BluetoothInfo(name: 'Printer 58', macAdress: 'BB:58'),
      ]);
      await tester.pumpWidget(
        MaterialApp(
          home: HalamanStrukToko(
            daftarPenjualan: [penjualan()],
            layananAkun: _AkunStruk(null),
            printer: printer,
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> tekan(Key key) async {
        await tester.ensureVisible(find.byKey(key));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(key));
        await tester.pump();
      }

      Future<void> tunggu(bool Function() kondisi) async {
        await tester.runAsync(() async {
          for (var i = 0; i < 200 && !kondisi(); i++) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            await tester.pump();
          }
        });
        expect(kondisi(), isTrue);
        await tester.pumpAndSettle();
      }

      expect(tester.getSize(find.byKey(const Key('kertas-struk'))).width, 384);
      await tekan(const Key('cetak-struk'));
      await tunggu(
        () => find.byKey(const Key('printer-AA:80')).evaluate().isNotEmpty,
      );
      expect(printer.koneksi, isEmpty);
      await tekan(const Key('printer-AA:80'));
      await tunggu(() => printer.hasilCetak.length == 1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('printer_struk_toko'), 'AA:80');
      expect(prefs.getString('nama_printer_struk_toko'), 'Printer 80');
      expect(prefs.getInt('kolom_struk_toko'), 48);
      expect(tester.getSize(find.byKey(const Key('kertas-struk'))).width, 576);
      expect(find.text('=' * 48), findsOneWidget);
      expect(find.text('-' * 48), findsNWidgets(2));
      final jumlah = find.text('Rp75.000');
      expect(
        tester.getBottomRight(jumlah.first).dx,
        closeTo(tester.getBottomRight(jumlah.last).dx, 0.1),
      );
      expect(printer.hasilCetak.single.sublist(0, 10), [
        27,
        64,
        29,
        118,
        48,
        0,
        72,
        0,
        128,
        0,
      ]);

      await tekan(const Key('cetak-struk'));
      await tunggu(() => printer.hasilCetak.length == 2);
      expect(printer.koneksi, ['AA:80', 'AA:80']);
      expect(find.byKey(const Key('printer-AA:80')), findsNothing);

      await tekan(const Key('ukuran-kertas-struk'));
      await tester.tap(find.text('58mm').last);
      await tester.pumpAndSettle();
      expect(prefs.getInt('kolom_struk_toko'), 32);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          home: HalamanStrukToko(
            daftarPenjualan: [penjualan()],
            layananAkun: _AkunStruk(null),
            printer: printer,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(const Key('kertas-struk'))).width, 384);
      await tekan(const Key('cetak-struk'));
      await tunggu(() => printer.hasilCetak.length == 3);
      expect(prefs.getInt('kolom_struk_toko'), 32);
      expect(printer.hasilCetak.last.sublist(0, 10), [
        27,
        64,
        29,
        118,
        48,
        0,
        48,
        0,
        128,
        0,
      ]);

      ScaffoldMessenger.of(
        tester.element(find.byKey(const Key('pengaturan-struk'))),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tekan(const Key('pilih-printer-struk'));
      await tunggu(
        () => find.byKey(const Key('printer-BB:58')).evaluate().isNotEmpty,
      );
      await tekan(const Key('printer-BB:58'));
      await tunggu(() => prefs.getString('printer_struk_toko') == 'BB:58');
      expect(prefs.getString('nama_printer_struk_toko'), 'Printer 58');
      expect(prefs.getInt('kolom_struk_toko'), 32);
      expect(printer.hasilCetak, hasLength(3));
    },
  );

  testWidgets('kegagalan printer terakhir menawarkan pemilihan ulang', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'printer_struk_toko': 'AA:80',
      'nama_printer_struk_toko': 'Printer 80',
      'kolom_struk_toko': 48,
    });
    final printer = _PrinterPalsu([
      BluetoothInfo(name: 'Printer 80', macAdress: 'AA:80'),
      BluetoothInfo(name: 'Printer 58', macAdress: 'BB:58'),
    ])..gagal.add('AA:80');
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanStrukToko(
          daftarPenjualan: [penjualan()],
          printer: printer,
          layananAkun: _AkunStruk(null),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('cetak-struk')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cetak-struk')));
    await tester.pumpAndSettle();
    expect(printer.koneksi, ['AA:80']);
    expect(find.byKey(const Key('printer-BB:58')), findsOneWidget);
    expect(printer.hasilCetak, isEmpty);
    await tester.tap(find.byKey(const Key('printer-BB:58')));
    await tester.pump();
    await tester.runAsync(() async {
      for (var i = 0; i < 200 && printer.hasilCetak.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    expect(printer.koneksi, ['AA:80', 'BB:58']);
    expect(printer.hasilCetak, hasLength(1));
    expect(printer.hasilCetak.single[6], 48);
    expect(
      (await SharedPreferences.getInstance()).getInt('kolom_struk_toko'),
      32,
    );
  });

  testWidgets('printer lama tanpa nama tetap terhubung dan ukuran terdeteksi', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'printer_struk_toko': 'AA:80'});
    final printer = _PrinterPalsu([
      BluetoothInfo(name: 'Thermal 80', macAdress: 'AA:80'),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanStrukToko(
          daftarPenjualan: [penjualan()],
          printer: printer,
          layananAkun: _AkunStruk(null),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('cetak-struk')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cetak-struk')));
    await tester.pump();
    await tester.runAsync(() async {
      for (var i = 0; i < 200 && printer.hasilCetak.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    final prefs = await SharedPreferences.getInstance();
    expect(printer.koneksi, ['AA:80']);
    expect(printer.hasilCetak, hasLength(1));
    expect(printer.hasilCetak.single[6], 72);
    expect(prefs.getString('nama_printer_struk_toko'), 'Thermal 80');
    expect(prefs.getInt('kolom_struk_toko'), 48);
    expect(find.byKey(const Key('printer-AA:80')), findsNothing);
  });

  testWidgets('struk campuran merangkum pembayaran dan catatan per item', (
    tester,
  ) async {
    final kedua = {
      ...penjualan(status: 0),
      'id': 43,
      'produk': 'Pulsa',
      'qty': 2,
      'harga_jual': 40000,
      'tanggal': '2026-12-02',
      'sn': 'SN 222',
    };
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanStrukToko(
          daftarPenjualan: [
            {...penjualan(), 'sn': 'SN 111'},
            kedua,
            {
              ...penjualan(status: 0),
              'id': 44,
              'produk': 'Buku',
              'qty': 1,
              'harga_jual': 10000,
              'nama_pembeli': 'Budi',
            },
            {
              ...penjualan(status: 0),
              'id': 45,
              'produk': 'Pena',
              'qty': 1,
              'harga_jual': 5000,
              'nama_pembeli': ' dewi ',
            },
          ],
          layananAkun: _AkunStruk(null),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final kertas = find.byKey(const Key('kertas-struk'));
    for (final teks in [
      '#TRX-42',
      '01/12/2026 ${DateFormat('HH:mm').format(DateTime.parse('2026-12-01T04:30:00Z').toLocal())}',
      'Dewi, Budi',
      'PARTLY ON CREDIT',
      'Paid',
      'Credit balance',
      '3 x Rp25.000',
      '2 x Rp20.000',
      'Rp75.000',
      'Rp40.000',
      'Rp55.000',
      'Rp130.000',
    ]) {
      expect(
        find.descendant(of: kertas, matching: find.text(teks)),
        teks == 'Rp75.000' ? findsNWidgets(2) : findsOneWidget,
      );
    }
    expect(find.text('#TRX-43'), findsNothing);
    expect(find.text('02/12/2026'), findsNothing);
    expect(find.text('PAID'), findsNothing);
    expect(find.text('ON CREDIT'), findsNothing);
    expect(find.text('Rp12.345'), findsNothing);
    expect(
      find.descendant(
        of: kertas,
        matching: find.text('--------------------------------'),
      ),
      findsNWidgets(2),
    );
    expect(find.text('SN: '), findsNWidgets(2));
    expect(
      tester.getTopLeft(find.text('3 x Rp25.000')).dx,
      closeTo(tester.getTopLeft(find.text('Token listrik')).dx, 2),
    );
    expect(
      tester.getBottomRight(find.text('Rp75.000').first).dx,
      closeTo(tester.getBottomRight(find.text('Rp130.000')).dx, 1),
    );
    expect(
      tester.getTopLeft(find.text('SN 111').first).dy,
      lessThan(tester.getTopLeft(find.text('Pulsa')).dy),
    );
    expect(
      tester.getTopLeft(find.text('SN 222').first).dy,
      greaterThan(tester.getTopLeft(find.text('Pulsa')).dy),
    );
    expect(find.byType(CheckboxListTile), findsNothing);
  });

  for (final status in [1, 0]) {
    testWidgets('struk ${status == 1 ? 'lunas' : 'kasbon'} penuh', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HalamanStrukToko(
            daftarPenjualan: [
              penjualan(status: status),
              {
                ...penjualan(status: status),
                'id': 43,
                'produk': 'Pulsa',
                'qty': 2,
                'harga_jual': 40000,
              },
            ],
            layananAkun: _AkunStruk(null),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rp115.000'), findsOneWidget);
      expect(find.text(status == 1 ? 'PAID' : 'ON CREDIT'), findsOneWidget);
      expect(find.text('Paid'), findsNothing);
      expect(find.text('Credit balance'), findsNothing);
      expect(find.text('#TRX-42'), findsOneWidget);
      expect(find.text('#TRX-43'), findsNothing);
      expect(find.text('Dewi'), status == 0 ? findsOneWidget : findsNothing);
    });
  }

  for (final kolom in [32, 48]) {
    for (final skenario in [
      (nama: 'lunas', pertama: 1, kedua: 1, status: 'PAID'),
      (nama: 'kasbon', pertama: 0, kedua: 0, status: 'ON CREDIT'),
      (nama: 'sebagian bon', pertama: 1, kedua: 0, status: 'PARTLY ON CREDIT'),
    ]) {
      testWidgets(
        'cetak struk gabungan ${skenario.nama} sesuai pratinjau pada ${kolom == 32 ? 58 : 80}mm',
        (tester) async {
          SharedPreferences.setMockInitialValues({
            'printer_struk_toko': 'AA:01',
            'nama_printer_struk_toko': 'Printer',
            'kolom_struk_toko': kolom,
          });
          final printer = _PrinterPalsu([
            BluetoothInfo(name: 'Printer', macAdress: 'AA:01'),
          ]);
          await tester.pumpWidget(
            MaterialApp(
              home: HalamanStrukToko(
                daftarPenjualan: [
                  {...penjualan(status: skenario.pertama), 'sn': 'SN-123'},
                  {
                    ...penjualan(status: skenario.kedua),
                    'id': 43,
                    'produk': 'Pulsa',
                    'qty': 2,
                    'harga_jual': 40000,
                  },
                ],
                layananAkun: _AkunStruk(null),
                printer: printer,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(skenario.status), findsOneWidget);
          expect(find.text('SN-123'), findsOneWidget);
          expect(find.text('Rp115.000'), findsOneWidget);
          expect(find.text('Rp12.345'), findsNothing);
          expect(
            find.text('Paid'),
            skenario.nama == 'sebagian bon' ? findsOneWidget : findsNothing,
          );
          expect(
            find.text('Credit balance'),
            skenario.nama == 'sebagian bon' ? findsOneWidget : findsNothing,
          );
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find
                .ancestor(
                  of: find.byKey(const Key('kertas-struk')),
                  matching: find.byType(RepaintBoundary),
                )
                .first,
          );
          final expected = await tester.runAsync(() async {
            final image = await boundary.toImage();
            try {
              final pixels = await image.toByteData(
                format: ui.ImageByteFormat.rawRgba,
              );
              expect(image.width, kolom * 12);
              return rasterStrukEscPos(
                pixels!.buffer.asUint8List(
                  pixels.offsetInBytes,
                  pixels.lengthInBytes,
                ),
                image.width,
                image.height,
              );
            } finally {
              image.dispose();
            }
          });
          await tester.ensureVisible(find.byKey(const Key('cetak-struk')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('cetak-struk')));
          await tester.pump();
          await tester.runAsync(() async {
            for (var i = 0; i < 200 && printer.hasilCetak.isEmpty; i++) {
              await Future<void>.delayed(const Duration(milliseconds: 20));
              await tester.pump();
            }
          });
          expect(printer.koneksi, ['AA:01']);
          expect(printer.hasilCetak, hasLength(1));
          expect(printer.hasilCetak.single, expected);
          await tester.pumpAndSettle();
        },
      );
    }
  }

  testWidgets('ringkasan status tersedia dalam bahasa Indonesia', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: const [Locale('id'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: HalamanStrukToko(
          daftarPenjualan: [
            penjualan(),
            {...penjualan(status: 0), 'id': 43, 'harga_jual': 40000},
          ],
          layananAkun: _AkunStruk(null),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final teks in [
      'Tanggal',
      'Dibayar (Lunas)',
      'Sisa Bon (Kasbon)',
      'SEBAGIAN BON',
    ]) {
      expect(find.text(teks), findsOneWidget);
    }
  });

  testWidgets('SN mengikuti data saat daftar transaksi berubah', (
    tester,
  ) async {
    Widget halaman(List<Map<String, dynamic>> daftar) => MaterialApp(
      home: HalamanStrukToko(
        daftarPenjualan: daftar,
        layananAkun: _AkunStruk(null),
      ),
    );
    await tester.pumpWidget(
      halaman([
        {...penjualan(), 'sn': 'SN lama'},
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('SN lama'), findsOneWidget);
    await tester.pumpWidget(
      halaman([
        penjualan(),
        {...penjualan(), 'id': 43, 'produk': 'Pulsa', 'sn': 'SN baru'},
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('SN lama'), findsNothing);
    expect(find.text('SN baru'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grand total tidak overflow untuk transaksi besar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanStrukToko(
          daftarPenjualan: [
            {...penjualan(), 'harga_jual': 9000000000000000000},
            {...penjualan(), 'id': 43, 'harga_jual': 8000000000000000000},
            {
              ...penjualan(status: 0),
              'id': 44,
              'harga_jual': 7000000000000000000,
            },
          ],
          layananAkun: _AkunStruk(null),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rp24.000.000.000.000.000.000'), findsOneWidget);
    expect(find.text('Rp17.000.000.000.000.000.000'), findsOneWidget);
    expect(find.text('Rp7.000.000.000.000.000.000'), findsNWidgets(2));
  });

  testWidgets(
    'struk menampilkan total, harga satuan, status dan catatan tanpa modal',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HalamanStrukToko(
            daftarPenjualan: [
              {...penjualan(), 'sn': 'SN 12345'},
            ],
            layananAkun: _AkunStruk(null),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rupiah = NumberFormat.currency(
        locale: 'id_ID',
        symbol: 'Rp',
        decimalDigits: 0,
      );
      expect(find.text('SAH Keuangan - Toko'), findsOneWidget);
      expect(find.text('#TRX-42'), findsOneWidget);
      expect(find.text('Token listrik'), findsOneWidget);
      expect(find.text('3 x ${rupiah.format(25000)}'), findsOneWidget);
      expect(find.text(rupiah.format(75000)), findsNWidgets(2));
      expect(find.text(rupiah.format(12345)), findsNothing);
      expect(find.text('PAID'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(find.text('SN 12345'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: HalamanStrukToko(
            daftarPenjualan: [
              {...penjualan(status: 0), 'sn': 'SN 12345'},
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('ON CREDIT'), findsOneWidget);
      expect(find.text('Dewi'), findsOneWidget);
    },
  );

  testWidgets('pengaturan struk disimpan dan dibaca kembali', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: HalamanStrukToko(daftarPenjualan: [penjualan()])),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pengaturan-struk')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('nama-toko-struk')),
      'Toko Mawar',
    );
    await tester.enterText(
      find.byKey(const Key('alamat-toko-struk')),
      'Jalan Melati',
    );
    await tester.enterText(
      find.byKey(const Key('telepon-toko-struk')),
      '08123456789',
    );
    await tester.enterText(find.byKey(const Key('kaki-struk')), 'Terima kasih');
    await tester.tap(find.byKey(const Key('simpan-profil-struk')));
    await tester.pumpAndSettle();
    expect(find.text('Toko Mawar'), findsOneWidget);
    expect(find.text('Jalan Melati'), findsOneWidget);
    expect(find.text('08123456789'), findsOneWidget);
    expect(find.text('Terima kasih'), findsOneWidget);
    expect(find.text('================================'), findsNWidgets(2));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(home: HalamanStrukToko(daftarPenjualan: [penjualan()])),
    );
    await tester.pumpAndSettle();
    expect(find.text('Toko Mawar'), findsOneWidget);
    expect(find.text('Jalan Melati'), findsOneWidget);
    expect(find.text('08123456789'), findsOneWidget);
    expect(find.text('Terima kasih'), findsOneWidget);
  });

  testWidgets('isi struk memiliki margin dan titik dua sejajar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanStrukToko(daftarPenjualan: [penjualan(status: 0)]),
      ),
    );
    await tester.pumpAndSettle();

    final kertas = find.byKey(const Key('kertas-struk'));
    final titikDua = find.descendant(of: kertas, matching: find.text(':'));
    expect(titikDua, findsNWidgets(4));
    final posisi = tester.getTopLeft(titikDua.first).dx;
    for (var i = 1; i < 4; i++) {
      expect(tester.getTopLeft(titikDua.at(i)).dx, closeTo(posisi, 0.01));
    }
    expect(
      tester.getTopLeft(find.byKey(const Key('produk-struk'))).dx,
      greaterThan(tester.getTopLeft(kertas).dx + 8),
    );
    expect(
      tester.getBottomRight(find.text('#TRX-42')).dx,
      lessThan(tester.getBottomRight(kertas).dx - 8),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'header menggunakan fallback profil dan tidak membuat baris kosong',
    (tester) async {
      final akun = _AkunStruk(
        const ProfilPengguna(
          uid: '1',
          nama: '  Nama Profil  ',
          email: 'user@example.test',
          nomorTelepon: '',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: HalamanStrukToko(
            daftarPenjualan: [penjualan()],
            layananAkun: akun,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final header = tester.widget<Column>(
        find.byKey(const Key('header-struk')),
      );
      expect(header.children, hasLength(2));
      final nama = tester.widget<Text>(find.text('Nama Profil'));
      expect(nama.textAlign, TextAlign.center);
      expect(nama.style?.fontWeight, FontWeight.bold);
      final pemisah = tester.widget<Text>(
        find.text('================================'),
      );
      expect(pemisah.data!.length, 32);
      expect(pemisah.textAlign, TextAlign.center);

      await tester.tap(find.byKey(const Key('pengaturan-struk')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('nama-toko-struk')),
        'Toko Saya',
      );
      await tester.enterText(
        find.byKey(const Key('alamat-toko-struk')),
        'Alamat Saya',
      );
      await tester.enterText(
        find.byKey(const Key('telepon-toko-struk')),
        '08123',
      );
      await tester.tap(find.byKey(const Key('simpan-profil-struk')));
      await tester.pumpAndSettle();
      expect(find.text('Nama Profil'), findsNothing);
      for (final teks in ['Toko Saya', 'Alamat Saya', '08123']) {
        expect(
          tester.widget<Text>(find.text(teks)).textAlign,
          TextAlign.center,
        );
      }
      expect(
        tester.widget<Column>(find.byKey(const Key('header-struk'))).children,
        hasLength(4),
      );

      await tester.tap(find.byKey(const Key('pengaturan-struk')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('nama-toko-struk')), ' ');
      await tester.enterText(find.byKey(const Key('alamat-toko-struk')), ' ');
      await tester.enterText(find.byKey(const Key('telepon-toko-struk')), ' ');
      await tester.tap(find.byKey(const Key('simpan-profil-struk')));
      await tester.pumpAndSettle();
      expect(find.text('Nama Profil'), findsOneWidget);
      expect(
        tester.widget<Column>(find.byKey(const Key('header-struk'))).children,
        hasLength(2),
      );
    },
  );

  testWidgets('tombol pengaturan dapat digunakan pada layar sempit', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(home: HalamanStrukToko(daftarPenjualan: [penjualan()])),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('pengaturan-struk')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nama-toko-struk')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pengaturan lama alamat dan HP tetap terbaca', (tester) async {
    SharedPreferences.setMockInitialValues({
      'profil_struk_toko':
          '{"nama":"","alamat":"Jalan Lama / 0812","kaki":"Terima kasih"}',
    });
    await tester.pumpWidget(
      MaterialApp(home: HalamanStrukToko(daftarPenjualan: [penjualan()])),
    );
    await tester.pumpAndSettle();
    expect(find.text('SAH Keuangan - Toko'), findsOneWidget);
    expect(find.text('Jalan Lama / 0812'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pengaturan-struk')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('alamat-toko-struk')))
          .controller!
          .text,
      'Jalan Lama / 0812',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('telepon-toko-struk')))
          .controller!
          .text,
      isEmpty,
    );
    await tester.tap(find.byKey(const Key('simpan-profil-struk')));
    await tester.pumpAndSettle();
    expect(find.text('Jalan Lama / 0812'), findsOneWidget);
  });

  testWidgets('bagikan menghasilkan file PNG struk gabungan', (tester) async {
    final folder = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('struk_test_'),
    ))!;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
    Map<dynamic, dynamic>? permintaan;
    messenger.setMockMethodCallHandler(
      pathChannel,
      (call) async => folder.path,
    );
    messenger.setMockMethodCallHandler(shareChannel, (call) async {
      permintaan = call.arguments as Map<dynamic, dynamic>;
      return 'dev.fluttercommunity.plus/share/unavailable';
    });
    addTearDown(() async {
      messenger.setMockMethodCallHandler(pathChannel, null);
      messenger.setMockMethodCallHandler(shareChannel, null);
      final file = File(
        '${folder.path}${Platform.pathSeparator}struk_toko_42.png',
      );
      if (await file.exists()) await file.delete();
      await folder.delete();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: HalamanStrukToko(
          daftarPenjualan: [
            {...penjualan(), 'sn': 'Token 987'},
            {...penjualan(), 'id': 43, 'produk': 'Pulsa', 'harga_jual': 40000},
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Token listrik'), findsOneWidget);
    expect(find.text('Pulsa'), findsOneWidget);
    expect(find.text('Rp115.000'), findsOneWidget);
    expect(find.text('Token 987'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('bagikan-struk')));
    await tester.tap(find.byKey(const Key('bagikan-struk')));
    await tester.pump();
    await tester.runAsync(() async {
      for (var i = 0; i < 100 && permintaan == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    expect(permintaan, isNotNull);
    expect(permintaan!['mimeTypes'], ['image/png']);
    final bytes = (await tester.runAsync(
      () => File((permintaan!['paths'] as List).single as String).readAsBytes(),
    ))!;
    expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
    expect(ByteData.sublistView(bytes).getUint32(16), 768);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('ukuran-kertas-struk')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ukuran-kertas-struk')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('80mm').last);
    await tester.pumpAndSettle();
    permintaan = null;
    await tester.ensureVisible(find.byKey(const Key('bagikan-struk')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bagikan-struk')));
    await tester.pump();
    await tester.runAsync(() async {
      for (var i = 0; i < 100 && permintaan == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    expect(permintaan, isNotNull);
    final png80 = (await tester.runAsync(
      () => File((permintaan!['paths'] as List).single as String).readAsBytes(),
    ))!;
    expect(ByteData.sublistView(png80).getUint32(16), 1152);
  });
}
