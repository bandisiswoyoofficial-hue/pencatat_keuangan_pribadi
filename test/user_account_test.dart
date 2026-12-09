import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as path;
import 'package:pencatat_keuangan_pribadi/services/app_security.dart';
import 'package:pencatat_keuangan_pribadi/services/google_drive_backup.dart';
import 'package:pencatat_keuangan_pribadi/screens/struk_toko.dart';
import 'package:pencatat_keuangan_pribadi/services/user_account_service.dart';
import 'package:pencatat_keuangan_pribadi/screens/user_menu.dart';

void main() {
  testWidgets(
    'menu pengguna menyimpan pengaturan header untuk pratinjau struk',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          home: HalamanMenuPengguna(
            keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
            layananGoogle: _Cadangan(),
            layananAkun: _FakeLayananAkunPengguna(),
            perbaruiKeamanan: () async {},
            muatUlangData: () async {},
            bahasa: 'id',
            tema: 'system',
            ukuranTeks: 'normal',
            jenisHuruf: 'default',
            simpanPengaturan: ({
              required bahasa,
              required tema,
              required ukuranTeks,
              required jenisHuruf,
            }) async {},
          ),
        ),
      );
      final menu = find.byKey(const Key('menu-pengaturan-struk'));
      await tester.ensureVisible(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('nama-toko-struk')),
        'Toko Menu',
      );
      await tester.enterText(
        find.byKey(const Key('alamat-toko-struk')),
        'Alamat Menu',
      );
      await tester.enterText(
        find.byKey(const Key('telepon-toko-struk')),
        '081111',
      );
      await tester.enterText(
        find.byKey(const Key('kaki-struk')),
        'Sampai jumpa',
      );
      await tester.tap(find.byKey(const Key('simpan-profil-struk')));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        MaterialApp(
          home: HalamanStrukToko(
            daftarPenjualan: [
              {
                'id': 1,
                'produk': 'Produk',
                'qty': 1,
                'harga_jual': 100,
                'status_lunas': 1,
                'tanggal': '2026-12-01',
                'dibuat_pada': '2026-12-01T04:30:00Z',
              },
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final teks in [
        'Toko Menu',
        'Alamat Menu',
        '081111',
        'Sampai jumpa',
      ]) {
        expect(find.text(teks), findsOneWidget);
      }
    },
  );

  test('profile cache persists locally and is isolated by account', () async {
    final penyimpanan = _Penyimpanan();
    final pertama = PenyimpananProfilLokal(penyimpanan: penyimpanan);
    await pertama.simpan('user-1', '+6281234567890');

    final setelahDibukaLagi = PenyimpananProfilLokal(penyimpanan: penyimpanan);
    expect(await setelahDibukaLagi.nomorTelepon('user-1'), '+6281234567890');
    expect(await setelahDibukaLagi.nomorTelepon('user-2'), isNull);
    await setelahDibukaLagi.simpan('user-2', '+6289876543210');
    expect(await pertama.nomorTelepon('user-1'), isNull);
    expect(await pertama.nomorTelepon('user-2'), '+6289876543210');
    await pertama.hapus();
    expect(await setelahDibukaLagi.nomorTelepon('user-2'), isNull);
  });

  test('invalid local profile data is reported', () async {
    final penyimpanan = _Penyimpanan();
    await penyimpanan.simpan('profil_pengguna_v1', '{"uid":"user-1"}');
    final profil = PenyimpananProfilLokal(penyimpanan: penyimpanan);
    await expectLater(profil.nomorTelepon('user-1'), throwsFormatException);
  });

  test('service rejects an empty profile name', () async {
    await expectLater(
      FirebaseAkunPengguna().simpanProfil(uid: 'user-1', nama: '   '),
      throwsArgumentError,
    );
  });

  testWidgets('outer profile avatar uses the Google profile photo', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = _FakeLayananAkunPengguna()
      ..profil = const ProfilPengguna(
        uid: 'user-1',
        nama: 'Budi Santoso',
        email: 'budi@example.com',
        nomorTelepon: '',
        fotoUrl: 'https://example.com/foto-google.jpg',
      );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FotoProfilAkun(layanan: service, ukuran: 40, versi: 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final avatar = tester.widget<Image>(find.byType(Image));
    expect(
      (avatar.image as NetworkImage).url,
      'https://example.com/foto-google.jpg',
    );
  });

  testWidgets('user menu refreshes its photo after saving and signing out', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await _siapkanFoto(tester);
    final service = _FakeLayananAkunPengguna();
    await service.masukDenganGoogle();
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanMenuPengguna(
          keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
          layananGoogle: _Cadangan(),
          layananAkun: service,
          perbaruiKeamanan: () async {},
          muatUlangData: () async {},
          bahasa: 'id',
          tema: 'system',
          ukuranTeks: 'normal',
          jenisHuruf: 'default',
          simpanPengaturan: ({
            required bahasa,
            required tema,
            required ukuranTeks,
            required jenisHuruf,
          }) async {},
        ),
      ),
    );
    await _tungguIo(tester);
    final kartu = find.byKey(const Key('menu-data-pengguna'));
    Finder gambarMenu() =>
        find.descendant(of: kartu, matching: find.byType(Image));
    expect(tester.widget<Image>(gambarMenu()).image, isA<NetworkImage>());

    await tester.tap(kartu);
    await _tungguIo(tester);
    await tester.tap(find.byKey(const Key('ubah-foto-profil')));
    await _tungguIo(tester);
    final simpan = find.byKey(const Key('simpan-profil-pengguna'));
    await tester.ensureVisible(simpan);
    await tester.tap(simpan);
    await _tungguIo(tester);
    final fotoPath = (await SharedPreferences.getInstance()).getString(
      'foto_profil_dXNlci0x',
    );
    final ikonProfil = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(Image),
    );
    expect(
      (tester.widget<Image>(ikonProfil).image as FileImage).file.path,
      fotoPath,
    );
    await tester.binding.handlePopRoute();
    await _tungguIo(tester);
    expect(
      (tester.widget<Image>(gambarMenu()).image as FileImage).file.path,
      fotoPath,
    );

    await tester.tap(kartu);
    await _tungguIo(tester);
    final keluar = find.text('Sign out');
    await tester.ensureVisible(keluar);
    await tester.pumpAndSettle();
    await tester.tap(keluar);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await _tungguIo(tester);
    expect(gambarMenu(), findsNothing);
    expect(
      find.descendant(of: kartu, matching: find.byIcon(Icons.person)),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('local photo persists, is isolated by account and can be reset', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final sumber = await _siapkanFoto(tester);
    final service = _FakeLayananAkunPengguna();
    await service.masukDenganGoogle();
    Widget halaman() => MaterialApp(
      home: HalamanAkunPengguna(
        layanan: service,
        keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
        layananGoogle: _Cadangan(),
        perbaruiKeamanan: () async {},
        muatUlangData: () async {},
      ),
    );
    await tester.pumpWidget(halaman());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ubah-foto-profil')));
    await _tungguIo(tester);
    final tombol = find.byKey(const Key('simpan-profil-pengguna'));
    await tester.ensureVisible(tombol);
    await tester.tap(tombol);
    await _tungguIo(tester);
    final preferences = await SharedPreferences.getInstance();
    final fotoPath = preferences.getString('foto_profil_dXNlci0x');
    expect(fotoPath, isNotNull);
    expect(fotoPath, isNot(sumber));
    expect(await tester.runAsync(() => File(fotoPath!).exists()), isTrue);
    expect(service.jumlahSimpan, 0);
    expect(tester.widget<FilledButton>(tombol).onPressed, isNull);
    await tester.runAsync(() => File(sumber).delete());

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(halaman());
    await _tungguIo(tester);
    expect(
      tester
          .widget<Image>(
            find.descendant(
              of: find.byKey(const Key('foto-profil-pengguna')),
              matching: find.byType(Image),
            ),
          )
          .image,
      isA<FileImage>(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FotoProfilAkun(layanan: service, ukuran: 40, versi: 0),
        ),
      ),
    );
    await _tungguIo(tester);
    expect(
      (tester.widget<Image>(find.byType(Image)).image as FileImage).file.path,
      fotoPath,
    );

    service.profil = const ProfilPengguna(
      uid: 'user-2',
      nama: 'Lain',
      email: 'lain@example.com',
      nomorTelepon: '',
      fotoUrl: 'https://example.com/lain.jpg',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FotoProfilAkun(layanan: service, ukuran: 40, versi: 1),
        ),
      ),
    );
    await _tungguIo(tester);
    expect(tester.widget<Image>(find.byType(Image)).image, isA<NetworkImage>());

    await service.masukDenganGoogle();
    await tester.pumpWidget(halaman());
    await _tungguIo(tester);
    await tester.tap(find.byKey(const Key('gunakan-foto-google')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(tombol);
    await tester.tap(tombol);
    await _tungguIo(tester);
    expect(service.jumlahSimpan, 0);
    expect(preferences.getString('foto_profil_dXNlci0x'), isNull);
    expect(await tester.runAsync(() => File(fotoPath!).exists()), isFalse);
    final fotoGoogle = tester.widget<Image>(
      find.descendant(
        of: find.byKey(const Key('foto-profil-pengguna')),
        matching: find.byType(Image),
      ),
    );
    expect(
      (fotoGoogle.image as NetworkImage).url,
      'https://example.com/foto-google.jpg',
    );
  });

  testWidgets('changes profile name without requiring a phone number', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = _FakeLayananAkunPengguna();
    await service.masukDenganGoogle();
    Widget halaman() => MaterialApp(
      home: HalamanAkunPengguna(
        layanan: service,
        keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
        layananGoogle: _Cadangan(),
        perbaruiKeamanan: () async {},
        muatUlangData: () async {},
      ),
    );
    await tester.pumpWidget(halaman());
    await tester.pumpAndSettle();
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('simpan-profil-pengguna')))
          .onPressed,
      isNull,
    );

    expect(
      find.descendant(
        of: find.byKey(const Key('ubah-nama-profil')),
        matching: find.byIcon(Icons.edit_outlined),
      ),
      findsNothing,
    );
    await tester.tap(find.text('Budi Santoso'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('nama-profil-pengguna')), '  ');
    await tester.tap(find.byKey(const Key('simpan-nama-profil')));
    await tester.pumpAndSettle();
    expect(find.text('Name cannot be empty.'), findsOneWidget);
    expect(service.profil!.nama, 'Budi Santoso');

    await tester.enterText(
      find.byKey(const Key('nama-profil-pengguna')),
      '  Nama Baru  ',
    );
    await tester.tap(find.byKey(const Key('simpan-nama-profil')));
    await tester.pumpAndSettle();
    expect(find.text('Nama Baru'), findsOneWidget);
    expect(service.profil!.nama, 'Budi Santoso');
    expect(service.profil!.nomorTelepon, isEmpty);
    expect(service.profil!.fotoUrl, 'https://example.com/foto-google.jpg');
    await tester.ensureVisible(find.byKey(const Key('simpan-profil-pengguna')));
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('simpan-profil-pengguna')))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.byKey(const Key('simpan-profil-pengguna')));
    await tester.pumpAndSettle();
    expect(service.profil!.nama, 'Nama Baru');
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('simpan-profil-pengguna')))
          .onPressed,
      isNull,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(halaman());
    await tester.pumpAndSettle();
    expect(find.text('Nama Baru'), findsOneWidget);
  });

  testWidgets('refreshes restored photo without discarding profile drafts', (
    tester,
  ) async {
    await initializeDateFormatting();
    SharedPreferences.setMockInitialValues({});
    final sumber = await _siapkanFoto(tester);
    final service = _FakeLayananAkunPengguna();
    await service.masukDenganGoogle();
    final cadangan = _CadanganFoto(sumber);
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanAkunPengguna(
          layanan: service,
          keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
          layananGoogle: cadangan,
          perbaruiKeamanan: () async {},
          muatUlangData: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budi Santoso'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('nama-profil-pengguna')),
      'Draft',
    );
    await tester.tap(find.byKey(const Key('simpan-nama-profil')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('daftar-data-pengguna')),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-backup-google')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('restore-google')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-restore-google')));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await _tungguIo(tester);
    await tester.drag(
      find.byKey(const Key('daftar-data-pengguna')),
      const Offset(0, 600),
    );
    await _tungguIo(tester);
    final gambar = tester.widget<Image>(
      find.descendant(
        of: find.byKey(const Key('foto-profil-pengguna')),
        matching: find.byType(Image),
      ),
    );
    expect((gambar.image as FileImage).file.path, sumber);
    expect(find.text('Draft'), findsOneWidget);
    expect(service.profil!.nama, 'Budi Santoso');
    await tester.pumpWidget(const SizedBox.shrink());
    await _tungguIo(tester);
  });

  testWidgets('reports a profile name save failure', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final service = _FakeLayananAkunPengguna()..gagalSimpanNama = true;
    await service.masukDenganGoogle();
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanAkunPengguna(
          layanan: service,
          keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
          layananGoogle: _Cadangan(),
          perbaruiKeamanan: () async {},
          muatUlangData: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ubah-nama-profil')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('nama-profil-pengguna')),
      'Nama Baru',
    );
    await tester.tap(find.byKey(const Key('simpan-nama-profil')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('simpan-profil-pengguna')));
    await tester.tap(find.byKey(const Key('simpan-profil-pengguna')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Failed to save profile:'), findsWidgets);
    expect(service.profil!.nama, 'Budi Santoso');
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('simpan-profil-pengguna')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('does not save a name if the active account changes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = _FakeLayananAkunPengguna();
    await service.masukDenganGoogle();
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanAkunPengguna(
          layanan: service,
          keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
          layananGoogle: _Cadangan(),
          perbaruiKeamanan: () async {},
          muatUlangData: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ubah-nama-profil')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('nama-profil-pengguna')),
      'Nama Baru',
    );
    service.profil = const ProfilPengguna(
      uid: 'user-2',
      nama: 'Pengguna lain',
      email: 'lain@example.com',
      nomorTelepon: '',
    );
    await tester.tap(find.byKey(const Key('simpan-nama-profil')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('simpan-profil-pengguna')));
    await tester.tap(find.byKey(const Key('simpan-profil-pengguna')));
    await tester.pumpAndSettle();
    expect(service.profil!.nama, 'Pengguna lain');
    expect(find.textContaining('Failed to save profile:'), findsWidgets);
  });

  testWidgets('signs in and saves a validated phone number', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final service = _FakeLayananAkunPengguna();
    var pemeriksaanPemulihan = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanAkunPengguna(
          layanan: service,
          keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
          layananGoogle: _Cadangan(),
          perbaruiKeamanan: () async {},
          muatUlangData: () async {},
          cekPemulihanOtomatis: () async => pemeriksaanPemulihan++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login-akun-google')));
    await tester.pumpAndSettle();

    expect(pemeriksaanPemulihan, 1);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('budi@example.com'), findsOneWidget);
    expect(find.byKey(const Key('foto-profil-pengguna')), findsOneWidget);
    expect(find.byKey(const Key('ubah-foto-profil')), findsOneWidget);
    final avatar = tester.widget<Image>(
      find.descendant(
        of: find.byKey(const Key('foto-profil-pengguna')),
        matching: find.byType(Image),
      ),
    );
    expect(
      (avatar.image as NetworkImage).url,
      'https://example.com/foto-google.jpg',
    );

    final tombol = find.byKey(const Key('simpan-profil-pengguna'));
    expect(tester.widget<FilledButton>(tombol).onPressed, isNull);
    await tester.enterText(
      find.byKey(const Key('nomor-telepon-pengguna')),
      '1234',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(tombol).onPressed, isNotNull);
    await tester.enterText(find.byKey(const Key('nomor-telepon-pengguna')), '');
    await tester.pump();
    expect(tester.widget<FilledButton>(tombol).onPressed, isNull);
    await tester.enterText(
      find.byKey(const Key('nomor-telepon-pengguna')),
      '1234',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('simpan-profil-pengguna')));
    await tester.pumpAndSettle();

    expect(find.text('Masukkan nomor telepon 8–15 digit.'), findsOneWidget);
    expect(service.nomorTeleponTersimpan, isNull);

    await tester.enterText(
      find.byKey(const Key('nomor-telepon-pengguna')),
      '+6281234567890',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('simpan-profil-pengguna')));
    await tester.pumpAndSettle();

    expect(service.nomorTeleponTersimpan, '+6281234567890');
  });

  testWidgets('stages and saves name phone and photo together', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final sumber = await _siapkanFoto(tester);
    final service = _FakeLayananAkunPengguna();
    var jadwalBackup = 0;
    await service.masukDenganGoogle();
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanAkunPengguna(
          layanan: service,
          keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
          layananGoogle: _Cadangan(),
          perbaruiKeamanan: () async {},
          muatUlangData: () async {},
          jadwalkanAutoBackup: () => jadwalBackup++,
        ),
      ),
    );
    await _tungguIo(tester);
    final tombol = find.byKey(const Key('simpan-profil-pengguna'));
    expect(tester.widget<FilledButton>(tombol).onPressed, isNull);
    await tester.tap(find.text('Budi Santoso'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('nama-profil-pengguna')),
      'Baru',
    );
    await tester.tap(find.byKey(const Key('simpan-nama-profil')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('nomor-telepon-pengguna')),
      '08123456789',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('ubah-foto-profil')));
    await _tungguIo(tester);

    expect(service.profil!.nama, 'Budi Santoso');
    expect(service.profil!.nomorTelepon, isEmpty);
    expect(
      (await SharedPreferences.getInstance()).getString('foto_profil_dXNlci0x'),
      isNull,
    );
    expect(tester.widget<FilledButton>(tombol).onPressed, isNotNull);
    await tester.ensureVisible(tombol);
    await tester.tap(tombol);
    await _tungguIo(tester);
    expect(service.jumlahSimpan, 1);
    expect(jadwalBackup, 1);
    expect(service.profil!.nama, 'Baru');
    expect(service.profil!.nomorTelepon, '08123456789');
    final tersimpan = (await SharedPreferences.getInstance()).getString(
      'foto_profil_dXNlci0x',
    );
    expect(tersimpan, isNotNull);
    expect(tersimpan, isNot(sumber));
    expect(tester.widget<FilledButton>(tombol).onPressed, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await _tungguIo(tester);
  });

  testWidgets('selecting and reverting a photo toggles save', (tester) async {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => r'C:\foto-baru.jpg');
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });
    final service = _FakeLayananAkunPengguna();
    await service.masukDenganGoogle();
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanAkunPengguna(
          layanan: service,
          keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
          layananGoogle: _Cadangan(),
          perbaruiKeamanan: () async {},
          muatUlangData: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final tombol = find.byKey(const Key('simpan-profil-pengguna'));
    expect(tester.widget<FilledButton>(tombol).onPressed, isNull);
    await tester.tap(find.byKey(const Key('ubah-foto-profil')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(tombol).onPressed, isNotNull);
    expect(service.jumlahSimpan, 0);
    await tester.tap(find.byKey(const Key('gunakan-foto-google')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(tombol).onPressed, isNull);
    expect(service.jumlahSimpan, 0);
  });

  testWidgets('rejects empty and oversized local photos without saving', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final sumber = await _siapkanFoto(tester);
    final service = _FakeLayananAkunPengguna();
    await service.masukDenganGoogle();
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanAkunPengguna(
          layanan: service,
          keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
          layananGoogle: _Cadangan(),
          perbaruiKeamanan: () async {},
          muatUlangData: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ubah-foto-profil')));
    await _tungguIo(tester);
    final tombol = find.byKey(const Key('simpan-profil-pengguna'));
    await tester.ensureVisible(tombol);
    for (final ukuran in [0, 5 * 1024 * 1024 + 1]) {
      await tester.runAsync(
        () => File(sumber).writeAsBytes(List.filled(ukuran, 0)),
      );
      await tester.tap(tombol);
      await _tungguIo(tester);
      expect(
        find.textContaining('Ukuran foto harus lebih dari 0'),
        findsWidgets,
      );
      expect(tester.widget<FilledButton>(tombol).onPressed, isNotNull);
      expect(service.jumlahSimpan, 0);
      expect(
        (await SharedPreferences.getInstance()).getString(
          'foto_profil_dXNlci0x',
        ),
        isNull,
      );
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await _tungguIo(tester);
  });

  testWidgets('reports a local photo failure after cloud changes are saved', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => r'C:\foto-baru.jpg');
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });
    final service = _FakeLayananAkunPengguna();
    await service.masukDenganGoogle();
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanAkunPengguna(
          layanan: service,
          keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
          layananGoogle: _Cadangan(),
          perbaruiKeamanan: () async {},
          muatUlangData: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('nomor-telepon-pengguna')),
      '08123456789',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('ubah-foto-profil')));
    await _tungguIo(tester);
    final tombol = find.byKey(const Key('simpan-profil-pengguna'));
    await tester.ensureVisible(tombol);
    await tester.tap(tombol);
    await _tungguIo(tester);
    expect(
      find.textContaining(
        'Name and phone were saved, but the local photo could not be saved',
      ),
      findsWidgets,
    );
    expect(tester.widget<FilledButton>(tombol).onPressed, isNotNull);
    expect(service.profil!.nomorTelepon, '08123456789');
    expect(service.jumlahSimpan, 1);
  });

  testWidgets('asks before leaving with unsaved profile changes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = _FakeLayananAkunPengguna();
    await service.masukDenganGoogle();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => HalamanAkunPengguna(
                    layanan: service,
                    keamanan: AppSecurityService(penyimpanan: _Penyimpanan()),
                    layananGoogle: _Cadangan(),
                    perbaruiKeamanan: () async {},
                    muatUlangData: () async {},
                  ),
                ),
              ),
              child: const Text('Open profile'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open profile'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('nomor-telepon-pengguna')),
      '08123456789',
    );
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Unsaved changes'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nomor-telepon-pengguna')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('buang-perubahan-profil')));
    await tester.pumpAndSettle();
    expect(find.text('Open profile'), findsOneWidget);
    expect(service.nomorTeleponTersimpan, isNull);
  });
}

Future<String> _siapkanFoto(WidgetTester tester) async {
  final direktori = (await tester.runAsync(
    () => Directory.systemTemp.createTemp('foto_profil_test_'),
  ))!;
  final sumber = File(path.join(direktori.path, 'sumber.png'));
  await tester.runAsync(
    () => sumber.writeAsBytes(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/aX8AAAAASUVORK5CYII=',
      ),
    ),
  );
  const pemilih = MethodChannel('plugins.flutter.io/image_picker');
  const penyedia = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(pemilih, (call) async => sumber.path);
  messenger.setMockMethodCallHandler(penyedia, (call) async => direktori.path);
  addTearDown(() async {
    messenger.setMockMethodCallHandler(pemilih, null);
    messenger.setMockMethodCallHandler(penyedia, null);
    final foto = Directory(path.join(direktori.path, 'foto_profil'));
    if (await foto.exists()) {
      await for (final item in foto.list()) {
        if (item is File) await item.delete();
      }
      await foto.delete();
    }
    if (await sumber.exists()) await sumber.delete();
    await direktori.delete();
  });
  return sumber.path;
}

Future<void> _tungguIo(WidgetTester tester) async {
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (i < 9) continue;
    final ubahFoto = find.byKey(const Key('ubah-foto-profil'));
    if (ubahFoto.evaluate().isEmpty ||
        tester.widget<OutlinedButton>(ubahFoto).onPressed != null) {
      return;
    }
  }
  throw StateError('Operasi foto profil belum selesai.');
}

class _FakeLayananAkunPengguna implements LayananAkunPengguna {
  ProfilPengguna? profil;
  String? nomorTeleponTersimpan;
  int jumlahSimpan = 0;
  bool gagalSimpanNama = false;

  @override
  bool get tersedia => true;

  @override
  Future<ProfilPengguna?> muatProfil() async => profil;

  @override
  Future<({String uid, String email})?> identitasGoogle() async {
    final user = profil;
    return user == null ? null : (uid: user.uid, email: user.email);
  }

  @override
  Future<ProfilPengguna> simpanProfil({
    required String uid,
    String? nama,
    String? nomorTelepon,
  }) async {
    if (gagalSimpanNama) throw StateError('Firestore tidak tersedia');
    if (uid != profil!.uid) throw StateError('Akun telah berubah');
    jumlahSimpan++;
    if (nomorTelepon != null) nomorTeleponTersimpan = nomorTelepon;
    profil = ProfilPengguna(
      uid: profil!.uid,
      nama: nama ?? profil!.nama,
      email: profil!.email,
      nomorTelepon: nomorTelepon ?? profil!.nomorTelepon,
      fotoUrl: profil!.fotoUrl,
    );
    return profil!;
  }

  @override
  Future<ProfilPengguna?> masukDenganGoogle() async {
    profil = const ProfilPengguna(
      uid: 'user-1',
      nama: 'Budi Santoso',
      email: 'budi@example.com',
      nomorTelepon: '',
      fotoUrl: 'https://example.com/foto-google.jpg',
    );
    return profil;
  }

  @override
  Future<void> keluar() async {
    profil = null;
  }
}

class _Penyimpanan implements PenyimpananAman {
  final Map<String, String> data = {};
  @override
  Future<String?> baca(String kunci) async => data[kunci];
  @override
  Future<void> simpan(String kunci, String nilai) async => data[kunci] = nilai;
  @override
  Future<void> hapus(String kunci) async => data.remove(kunci);
}

class _Cadangan implements LayananCadanganGoogle {
  @override
  bool get tersedia => true;
  @override
  Future<String?> muatAkun() async => null;
  @override
  Future<String?> masuk() async => null;
  @override
  Future<void> keluar() async {}
  @override
  Future<DateTime?> waktuCadangan() async => null;
  @override
  Future<void> buatCadangan({
    required String uid,
    required Future<void> Function() pastikanAkun,
  }) async {}
  @override
  Future<void> pulihkanCadangan({
    required String uid,
    required Future<void> Function() pastikanAkun,
  }) async {}
}

class _CadanganFoto extends _Cadangan {
  _CadanganFoto(this.foto);
  final String foto;

  @override
  Future<String?> muatAkun() async => 'budi@example.com';

  @override
  Future<DateTime?> waktuCadangan() async => DateTime(2026);

  @override
  Future<void> pulihkanCadangan({
    required String uid,
    required Future<void> Function() pastikanAkun,
  }) async {
    expect(uid, 'user-1');
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('foto_profil_dXNlci0x', foto);
  }
}
