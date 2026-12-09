import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/services/app_security.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:pencatat_keuangan_pribadi/services/layanan_auto_backup.dart';
import 'package:pencatat_keuangan_pribadi/main.dart';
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
  testWidgets('forms and payments synchronize cash with reversals', (
    tester,
  ) async {
    await tester.runAsync(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final directory = await Directory.systemTemp.createTemp(
        'pembayaran_kas_tagihan_',
      );
      await databaseFactory.setDatabasesPath(directory.path);
      final helper = DBHelper();
      final db = await helper.database;
      final bank = await helper.tambahRekening('Bank Uji', saldoAwal: 500);
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
          .drawRect(const ui.Rect.fromLTWH(0, 0, 1, 1), ui.Paint());
      final picture = recorder.endRecording();
      final gambar = await picture.toImage(1, 1);
      final png = (await gambar.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      gambar.dispose();
      picture.dispose();
      final fileBukti = File('${directory.path}\\bukti.png');
      await fileBukti.writeAsBytes(png);
      const jpg =
          '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAA0JCgsKCA0LCgsODg0PEyAVExISEyccHhcgLikxMC4pLSwzOko+MzZGNywtQFdBRkxOUlNSMj5aYVpQYEpRUk//2wBDAQ4ODhMREyYVFSZPNS01T09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0//wAARCAABAAEDASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAb/xAAUEAEAAAAAAAAAAAAAAAAAAAAA/8QAFQEBAQAAAAAAAAAAAAAAAAAABQf/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIRAxEAPwCfADKS/9k=';
      final fileJpg = File('${directory.path}\\bukti.jpg');
      await fileJpg.writeAsBytes(base64Decode(jpg));
      final fileTidakValid = File('${directory.path}\\bukti.txt');
      await fileTidakValid.writeAsString('bukan gambar');
      final fileTerlaluBesar = File('${directory.path}\\besar.png');
      await fileTerlaluBesar.writeAsBytes(
        List<int>.filled(ukuranMaksimumBuktiPembayaran + 1, 0),
      );
      String? pilihanGambar = fileBukti.path;
      const saluranGambar = MethodChannel('plugins.flutter.io/image_picker');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(saluranGambar, (call) async {
        expect(call.method, 'pickImage');
        return pilihanGambar;
      });
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() async {
        messenger.setMockMethodCallHandler(saluranGambar, null);
        debugDefaultTargetPlatformOverride = null;
        if (db.isOpen) await db.close();
        await directory.delete(recursive: true);
      });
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
        fail('Perubahan antarmuka tidak selesai.');
      }

      Future<void> tungguPembayaran(int nominal) async {
        for (var i = 0; i < 100; i++) {
          if ((await helper.ambilSemuaPembayaranKelompok()).any(
            (item) => item['nominal'] == nominal,
          )) {
            return;
          }
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
        fail('Pembayaran tidak tersimpan.');
      }

      Future<int> saldo() async =>
          (await helper.ambilSemuaRekening()).singleWhere(
                (item) => item['id'] == bank,
              )['saldo']
              as int;
      Future<void> pilihBank() async {
        await tester.ensureVisible(find.byKey(const Key('rekening-tagihan')));
        await tester.tap(find.byKey(const Key('rekening-tagihan')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bank Uji').last);
        await tester.pumpAndSettle();
      }

      Future<void> konfirmasiJikaMuncul() async {
        await tester.pumpAndSettle();
        final tombol = find.byKey(const Key('konfirmasi-pembayaran'));
        if (tombol.evaluate().isNotEmpty) {
          await tester.tap(tombol);
          await tester.pumpAndSettle();
        }
      }

      Future<void> pilihBukti() async {
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pilih-bukti-pembayaran')));
        await tunggu(() => find.text('Hapus bukti').evaluate().isNotEmpty);
      }

      for (final jenis in ['hutang', 'piutang']) {
        final buktiAktif = jenis == 'hutang' ? base64Encode(png) : jpg;
        pilihanGambar = jenis == 'hutang' ? fileBukti.path : fileJpg.path;
        final tagihan = await helper.tambahTransaksi({
          'judul': 'Tagihan lama',
          'nama_orang': 'Andi',
          'jenis': jenis,
          'nominal': 100,
          'tanggal': '2026-01-01',
        });
        final cicilan = await helper.tambahTransaksi({
          'judul': 'Cicilan lama',
          'nama_orang': 'Andi',
          'jenis': jenis,
          'nominal': 100,
          'tanggal': '2026-01-01',
          'jadwal_angsuran': [
            {'nominal': 40, 'tanggal_jatuh_tempo': '2026-02-01'},
            {'nominal': 60, 'tanggal_jatuh_tempo': '2026-03-01'},
          ],
        });
        final jadwal = (await helper.ambilSemuaJadwalAngsuran()).first;
        await tester.pumpWidget(AplikasiKeuangan(keamanan: keamanan));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hutang'));
        await tester.pumpAndSettle();
        final grup = find.byKey(ValueKey('grup-tagihan-andi-$jenis'));
        await tunggu(() => grup.evaluate().isNotEmpty);
        await tester.tap(grup);
        await tester.pumpAndSettle();

        final bayar = find.byKey(
          ValueKey('${jenis == 'hutang' ? 'memberi' : 'terima'}-tagihan-andi'),
        );
        await tester.tap(bayar);
        await tester.pumpAndSettle();
        await pilihBank();
        await tester.enterText(
          find.byKey(const Key('keterangan-arus-tagihan')),
          'Pembayaran sekolah',
        );
        await tester.enterText(
          find.byKey(const Key('nominal-arus-tagihan')),
          '20',
        );
        await tester.ensureVisible(
          find.byKey(const Key('simpan-arus-tagihan')),
        );
        await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Batal').last);
        await tester.pumpAndSettle();
        expect(await helper.ambilSemuaPembayaranKelompok(), isEmpty);
        expect(await saldo(), 500);
        await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
        if (jenis == 'hutang') {
          await tester.pumpAndSettle();
          pilihanGambar = null;
          await tester.tap(find.byKey(const Key('pilih-bukti-pembayaran')));
          await tester.pumpAndSettle();
          expect(find.text('Hapus bukti'), findsNothing);
          pilihanGambar = fileTidakValid.path;
          await tester.tap(find.byKey(const Key('pilih-bukti-pembayaran')));
          await tunggu(
            () => find
                .text('Bukti pembayaran harus berupa PNG atau JPG yang valid.')
                .evaluate()
                .isNotEmpty,
          );
          pilihanGambar = fileTerlaluBesar.path;
          await tester.tap(find.byKey(const Key('pilih-bukti-pembayaran')));
          await tunggu(
            () => find
                .text('Bukti pembayaran maksimal 5 MB.')
                .evaluate()
                .isNotEmpty,
          );
          pilihanGambar = fileBukti.path;
        }
        await pilihBukti();
        await prefs.setBool(LayananAutoBackup.kunciPerluBackup, false);
        await konfirmasiJikaMuncul();
        await tunggu(
          () => find.byKey(const Key('simpan-arus-tagihan')).evaluate().isEmpty,
        );
        await tunggu(
          () => prefs.getBool(LayananAutoBackup.kunciPerluBackup) == true,
        );
        final pembayaran = (await helper.ambilSemuaPembayaranKelompok()).single;
        expect(pembayaran['rekening_id'], bank);
        expect(pembayaran['pengaruhi_saldo'], 1);
        expect(pembayaran['keterangan'], 'Pembayaran sekolah');
        expect(pembayaran['bukti_pembayaran'], buktiAktif);
        expect(await saldo(), jenis == 'hutang' ? 480 : 520);
        final backup = await helper.buatDataCadangan();
        expect((jsonDecode(backup) as Map<String, dynamic>)['versi'], 8);
        final rusak = jsonDecode(backup) as Map<String, dynamic>;
        (rusak['pembayaran_kelompok'] as List).single['bukti_pembayaran'] =
            'bukan-base64';
        await expectLater(
          helper.pulihkanDataCadangan(jsonEncode(rusak)),
          throwsFormatException,
        );
        (rusak['pembayaran_kelompok'] as List).single['bukti_pembayaran'] =
            base64Encode(png.sublist(0, 8));
        await expectLater(
          helper.pulihkanDataCadangan(jsonEncode(rusak)),
          throwsFormatException,
        );
        expect(await saldo(), jenis == 'hutang' ? 480 : 520);
        final versiLama = jsonDecode(backup) as Map<String, dynamic>;
        versiLama['versi'] = 3;
        for (final tabel in ['angsuran', 'pembayaran_kelompok']) {
          for (final item in versiLama[tabel] as List) {
            item.remove('bukti_pembayaran');
          }
        }
        await helper.pulihkanDataCadangan(jsonEncode(versiLama));
        expect(
          (await helper.ambilSemuaPembayaranKelompok())
              .single['bukti_pembayaran'],
          isNull,
        );
        await helper.pulihkanDataCadangan(backup);
        expect(
          (await helper.ambilSemuaPembayaranKelompok())
              .single['bukti_pembayaran'],
          buktiAktif,
        );
        expect(
          (await helper.ambilSemuaPembayaranKelompok()).single['keterangan'],
          'Pembayaran sekolah',
        );
        await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
        await tester.pumpAndSettle();
        final hapusBayar = find.byKey(
          ValueKey('hapus-pembayaran-kelompok-${pembayaran['id']}'),
        );
        final lihatBukti = find.byKey(
          ValueKey('lihat-bukti-kelompok-${pembayaran['id']}'),
        );
        await tester.ensureVisible(lihatBukti);
        await tester.tap(lihatBukti);
        await tester.pumpAndSettle();
        expect(find.byType(Image), findsWidgets);
        await tester.tap(find.text('Tutup').last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(hapusBayar);
        await tester.tap(hapusBayar);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus').last);
        await tunggu(() => hapusBayar.evaluate().isEmpty);
        expect(await saldo(), 500);

        await tester.tap(find.byKey(const Key('tagihan-belum-dibayar')));
        await tester.pumpAndSettle();
        await tester.tap(bayar);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pengaruhi-saldo-tagihan')));
        await tester.enterText(
          find.byKey(const Key('nominal-arus-tagihan')),
          '5',
        );
        await tester.ensureVisible(
          find.byKey(const Key('simpan-arus-tagihan')),
        );
        await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
        await konfirmasiJikaMuncul();
        await tunggu(
          () => find.byKey(const Key('simpan-arus-tagihan')).evaluate().isEmpty,
        );
        expect(await saldo(), 500);
        final tanpaKas = (await helper.ambilSemuaPembayaranKelompok()).single;
        expect(tanpaKas['pengaruhi_saldo'], 0);

        await tester.tap(find.byKey(const Key('lunasi-kelompok-tagihan')));
        await tester.pumpAndSettle();
        await pilihBank();
        await pilihBukti();
        await konfirmasiJikaMuncul();
        await tungguPembayaran(95);
        final manual = (await helper.ambilSemuaPembayaranKelompok())
            .singleWhere((item) => item['nominal'] == 95);
        expect(manual['rekening_id'], bank);
        expect(manual['bukti_pembayaran'], buktiAktif);
        expect(manual['keterangan'], 'Pembayaran');
        expect(await saldo(), jenis == 'hutang' ? 405 : 595);
        await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
        await tester.pumpAndSettle();
        final hapusManual = find.byKey(
          ValueKey('hapus-pembayaran-kelompok-${manual['id']}'),
        );
        await tunggu(() => hapusManual.evaluate().isNotEmpty);
        await tester.ensureVisible(hapusManual);
        await tester.tap(hapusManual);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus').last);
        await tunggu(() => hapusManual.evaluate().isEmpty);
        expect(await saldo(), 500);
        await tester.tap(find.byKey(const Key('tagihan-belum-dibayar')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(ValueKey('jadwal-tagihan-$cicilan')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pengaruhi-saldo-tagihan')));
        final checkbox = find.byKey(ValueKey('jadwal-cicilan-${jadwal['id']}'));
        await tester.ensureVisible(checkbox);
        await tester.tap(checkbox);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Batal').last);
        await tester.pumpAndSettle();
        expect(tester.widget<CheckboxListTile>(checkbox).value, isFalse);
        expect(await saldo(), 500);
        await prefs.setBool(LayananAutoBackup.kunciPerluBackup, false);
        await tester.tap(checkbox);
        await pilihBukti();
        await konfirmasiJikaMuncul();
        await tunggu(
          () => tester.widget<CheckboxListTile>(checkbox).value == true,
        );
        await tunggu(
          () => prefs.getBool(LayananAutoBackup.kunciPerluBackup) == true,
        );
        expect(
          (await helper.ambilAngsuran(cicilan)).single['pengaruhi_saldo'],
          0,
        );
        expect(
          (await helper.ambilAngsuran(cicilan)).single['bukti_pembayaran'],
          buktiAktif,
        );
        expect(await saldo(), 500);
        await tester.ensureVisible(checkbox);
        await tester.tap(checkbox);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Batal').last);
        await tester.pumpAndSettle();
        expect(tester.widget<CheckboxListTile>(checkbox).value, isTrue);
        await prefs.setBool(LayananAutoBackup.kunciPerluBackup, false);
        await tester.tap(checkbox);
        await konfirmasiJikaMuncul();
        await tunggu(
          () => tester.widget<CheckboxListTile>(checkbox).value == false,
        );
        await tunggu(
          () => prefs.getBool(LayananAutoBackup.kunciPerluBackup) == true,
        );
        await tester.ensureVisible(
          find.byKey(const Key('pengaruhi-saldo-tagihan')),
        );
        await tester.tap(find.byKey(const Key('pengaruhi-saldo-tagihan')));
        await tester.pumpAndSettle();
        await pilihBank();
        await tester.ensureVisible(checkbox);
        await tester.tap(checkbox);
        await konfirmasiJikaMuncul();
        await tunggu(
          () => tester.widget<CheckboxListTile>(checkbox).value == true,
        );
        expect(await saldo(), jenis == 'hutang' ? 460 : 540);
        final bayarCicilan = (await helper.ambilAngsuran(cicilan)).single;
        expect(bayarCicilan['rekening_id'], bank);
        await tester.ensureVisible(checkbox);
        await tester.tap(checkbox);
        await konfirmasiJikaMuncul();
        await tunggu(
          () => tester.widget<CheckboxListTile>(checkbox).value == false,
        );
        expect(await saldo(), 500);

        await tester.ensureVisible(checkbox);
        await tester.tap(checkbox);
        await pilihBukti();
        await konfirmasiJikaMuncul();
        await tunggu(
          () => tester.widget<CheckboxListTile>(checkbox).value == true,
        );
        await tester.ensureVisible(find.byKey(const Key('tab-riwayat')));
        await tester.tap(find.byKey(const Key('tab-riwayat')));
        await tester.pump(const Duration(milliseconds: 400));
        final riwayat = (await helper.ambilAngsuran(cicilan)).single;
        expect(riwayat['bukti_pembayaran'], buktiAktif);
        final backupCicilan = await helper.buatDataCadangan();
        await helper.pulihkanDataCadangan(backupCicilan);
        expect(
          (await helper.ambilAngsuran(cicilan)).single['bukti_pembayaran'],
          buktiAktif,
        );
        final lihatBuktiCicilan = find.byKey(
          ValueKey('lihat-bukti-angsuran-${riwayat['id']}'),
        );
        await tunggu(() => lihatBuktiCicilan.evaluate().isNotEmpty);
        tester.widget<TextButton>(lihatBuktiCicilan).onPressed!.call();
        await tester.pumpAndSettle();
        expect(find.byType(Image), findsWidgets);
        await tester.tap(find.text('Tutup').last);
        await tester.pumpAndSettle();
        final menu = find.byKey(ValueKey('menu-cicilan-${riwayat['id']}'));
        await tunggu(() => menu.evaluate().isNotEmpty);
        await tester.ensureVisible(menu);
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(ValueKey('hapus-cicilan-${riwayat['id']}')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('konfirmasi-hapus-cicilan')));
        await tunggu(() => menu.evaluate().isEmpty);
        expect(await saldo(), 500);

        await tester.tap(find.byKey(const Key('tab-jadwal')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(checkbox);
        await tester.tap(checkbox);
        await konfirmasiJikaMuncul();
        await tunggu(
          () => tester.widget<CheckboxListTile>(checkbox).value == true,
        );
        expect(await saldo(), jenis == 'hutang' ? 460 : 540);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(bayar);
        await tester.pumpAndSettle();
        await pilihBank();
        await tester.enterText(
          find.byKey(const Key('nominal-arus-tagihan')),
          '10',
        );
        await tester.ensureVisible(
          find.byKey(const Key('simpan-arus-tagihan')),
        );
        await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
        await konfirmasiJikaMuncul();
        await tunggu(
          () => find.byKey(const Key('simpan-arus-tagihan')).evaluate().isEmpty,
        );
        expect(await saldo(), jenis == 'hutang' ? 450 : 550);
        await tester.tap(find.byKey(const Key('menu-aksi-kelompok-tagihan')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('hapus-kelompok-tagihan')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('konfirmasi-hapus-kelompok-tagihan')),
        );
        await tunggu(() => grup.evaluate().isEmpty);
        expect(await saldo(), 500);
        expect(await helper.ambilAngsuran(cicilan), isEmpty);
        expect(await helper.ambilAngsuran(tagihan), isEmpty);
        expect(await helper.ambilSemuaPembayaranKelompok(), isEmpty);
        expect(
          await db.query('transaksi', where: 'is_arus_kas_hutang = 1'),
          isEmpty,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
      pilihanGambar = fileBukti.path;
      await tester.pumpWidget(AplikasiKeuangan(keamanan: keamanan));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rekening'));
      await tester.pumpAndSettle();
      await tunggu(
        () => find.byKey(ValueKey('rekening-$bank')).evaluate().isNotEmpty,
      );
      await tester.tap(find.text('Hutang'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rekening-tagihan')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bank Uji').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('judul-transaksi')),
        'Pinjam',
      );
      await tester.enterText(
        find.byKey(const Key('nama-orang-transaksi')),
        'Budi',
      );
      await tester.enterText(find.byKey(const Key('nominal-transaksi')), '100');
      await tester.ensureVisible(find.byKey(const Key('sistem-cicilan')));
      await tester.tap(find.byKey(const Key('sistem-cicilan')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('uang-muka-transaksi')));
      await tester.enterText(
        find.byKey(const Key('uang-muka-transaksi')),
        '20',
      );
      await tester.ensureVisible(find.byKey(const Key('jumlah-bulan-cicilan')));
      await tester.enterText(
        find.byKey(const Key('jumlah-bulan-cicilan')),
        '2',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.tap(find.text('Simpan Catatan'));
      await pilihBukti();
      await konfirmasiJikaMuncul();
      await tester.pumpAndSettle();
      await tunggu(
        () => find
            .byKey(const ValueKey('grup-tagihan-budi-hutang'))
            .evaluate()
            .isNotEmpty,
      );

      final tagihan = (await helper.ambilSemuaTransaksi()).singleWhere(
        (row) => row['jenis'] == 'hutang',
      );
      expect(tagihan['rekening_id'], bank);
      expect(tagihan['pengaruhi_saldo'], 1);
      expect(tagihan['total_terbayar'], 20);
      expect(
        (await helper.ambilAngsuran(tagihan['id'] as int)).single['nominal'],
        20,
      );
      expect(
        (await helper.ambilAngsuran(tagihan['id'] as int))
            .single['bukti_pembayaran'],
        base64Encode(png),
      );
      expect(
        (await helper.ambilSemuaRekening()).singleWhere(
          (row) => row['id'] == bank,
        )['saldo'],
        580,
      );
      await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-hutang')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('terima-tagihan-budi')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pengaruhi-saldo-tagihan')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('keterangan-arus-tagihan')),
        'Lama',
      );
      await tester.enterText(
        find.byKey(const Key('nominal-arus-tagihan')),
        '50',
      );
      await tester.ensureVisible(find.byKey(const Key('sistem-cicilan')));
      await tester.tap(find.byKey(const Key('sistem-cicilan')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('uang-muka-transaksi')));
      await tester.enterText(
        find.byKey(const Key('uang-muka-transaksi')),
        '10',
      );
      await tester.ensureVisible(find.byKey(const Key('jumlah-bulan-cicilan')));
      await tester.enterText(
        find.byKey(const Key('jumlah-bulan-cicilan')),
        '2',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('simpan-arus-tagihan')));
      await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
      await pilihBukti();
      await konfirmasiJikaMuncul();
      await tester.pumpAndSettle();
      await tunggu(
        () => find.byKey(const Key('simpan-arus-tagihan')).evaluate().isEmpty,
      );
      final lama = (await helper.ambilSemuaTransaksi()).singleWhere(
        (row) => row['judul'] == 'Lama',
      );
      expect(lama['pengaruhi_saldo'], 0);
      expect(lama['rekening_id'], isNull);
      expect(lama['total_terbayar'], 10);
      expect(
        (await helper.ambilAngsuran(lama['id'] as int))
            .single['bukti_pembayaran'],
        base64Encode(png),
      );
      expect(
        (await helper.ambilSemuaRekening()).singleWhere(
          (row) => row['id'] == bank,
        )['saldo'],
        580,
      );
      await tester.tap(find.byKey(const ValueKey('terima-tagihan-budi')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rekening-tagihan')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bank Uji').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('keterangan-arus-tagihan')),
        'Tambahan',
      );
      await tester.enterText(
        find.byKey(const Key('nominal-arus-tagihan')),
        '30',
      );
      await tester.ensureVisible(find.byKey(const Key('simpan-arus-tagihan')));
      await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
      await konfirmasiJikaMuncul();
      await tunggu(
        () => find.byKey(const Key('simpan-arus-tagihan')).evaluate().isEmpty,
      );
      final tambahan = (await helper.ambilSemuaTransaksi()).singleWhere(
        (row) => row['jenis'] == 'hutang' && row['judul'] == 'Tambahan',
      );
      expect(tambahan['pengaruhi_saldo'], 1);
      expect(tambahan['rekening_id'], bank);
      expect(
        (await helper.ambilSemuaRekening()).singleWhere(
          (row) => row['id'] == bank,
        )['saldo'],
        610,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      const saluranNotifikasi = MethodChannel(
        'com.example.pencatat_keuangan_pribadi/notifikasi',
      );
      final tungguNotifikasi = Completer<void>();
      var pembacaanNotifikasi = 0;
      messenger.setMockMethodCallHandler(saluranNotifikasi, (call) async {
        if (call.method == 'ambilNotifikasiTransaksi') {
          pembacaanNotifikasi++;
          await tungguNotifikasi.future;
          return [
            {
              'id': 'notifikasi-bersamaan',
              'nominal': 123,
              'jenis': 'pemasukan',
              'aplikasi': 'Uji',
              'tanggal': DateTime.now().toIso8601String(),
            },
          ];
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(saluranNotifikasi, null);
      });
      await tester.pumpWidget(AplikasiKeuangan(keamanan: keamanan));
      await tunggu(() => pembacaanNotifikasi == 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      tungguNotifikasi.complete();
      await tester.tap(find.text('Arus Kas'));
      await tunggu(() => find.text('Transaksi Uji').evaluate().isNotEmpty);
      expect(pembacaanNotifikasi, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
