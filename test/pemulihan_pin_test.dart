import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/screens/access_gate.dart';
import 'package:pencatat_keuangan_pribadi/services/app_security.dart';
import 'package:pencatat_keuangan_pribadi/screens/pemulihan_pin.dart';

class _Penyimpanan implements PenyimpananAman {
  final Map<String, String> data = {};
  @override
  Future<String?> baca(String kunci) async => data[kunci];
  @override
  Future<void> simpan(String kunci, String nilai) async => data[kunci] = nilai;
  @override
  Future<void> hapus(String kunci) async => data.remove(kunci);
}

class _PenyimpananTertunda extends _Penyimpanan {
  final Completer<String?> hasil = Completer<String?>();

  @override
  Future<String?> baca(String kunci) => hasil.future;
}

class _PemulihanPalsu implements LayananPemulihanPin {
  bool googleBenar = false;
  bool menunggu = false;
  @override
  bool get tersedia => true;
  @override
  Future<bool> daftarkan({
    required String uidDiharapkan,
    required String emailDiharapkan,
  }) async => true;
  @override
  Future<void> kirimTautan() async => menunggu = true;
  @override
  Future<bool> verifikasiGoogle() async {
    if (!googleBenar) throw StateError('Akun tidak cocok');
    return true;
  }

  @override
  Future<bool> verifikasiTautan(Uri uri) async {
    if (!menunggu || uri.toString() != 'https://contoh.test/valid') {
      return false;
    }
    menunggu = false;
    return true;
  }
}

void main() {
  late AppSecurityService keamanan;
  late _PemulihanPalsu pemulihan;
  late StreamController<Uri> tautan;

  setUp(() async {
    keamanan = AppSecurityService(
      penyimpanan: _Penyimpanan(),
      penghitungHashPin: (pin, salt, iterations) async => [
        ...pin.codeUnits,
        ...salt,
      ],
    );
    pemulihan = _PemulihanPalsu();
    tautan = StreamController<Uri>.broadcast();
    await keamanan.aturPin('123456');
  });

  tearDown(() async => tautan.close());

  testWidgets('animates the startup logo while security is loading', (
    tester,
  ) async {
    final penyimpanan = _PenyimpananTertunda();
    await tester.pumpWidget(
      MaterialApp(
        home: GerbangAkses(
          keamanan: AppSecurityService(penyimpanan: penyimpanan),
          pembangunHalaman: (_, _, _) => const Scaffold(body: Text('Terbuka')),
        ),
      ),
    );
    final logo = find.byKey(const Key('logo-pembuka'));
    expect(logo, findsOneWidget);
    final skala = find.ancestor(
      of: logo,
      matching: find.byType(ScaleTransition),
    );
    final awal = tester.widget<ScaleTransition>(skala).scale.value;
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.widget<ScaleTransition>(skala).scale.value,
      greaterThan(awal),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(logo, findsOneWidget);
    expect(find.text('Terbuka'), findsNothing);
    penyimpanan.hasil.complete(null);
    await tester.pumpAndSettle();
    expect(logo, findsNothing);
    expect(find.text('Terbuka'), findsOneWidget);
  });

  testWidgets(
    'reduced motion skips the startup animation without bypassing PIN',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: GerbangAkses(
              keamanan: keamanan,
              pemulihanPin: pemulihan,
              tautanPemulihan: tautan.stream,
              pembangunHalaman: (_, _, _) =>
                  const Scaffold(body: Text('Terbuka')),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('pin-login')), findsOneWidget);
      expect(find.text('Terbuka'), findsNothing);
    },
  );

  testWidgets('finishes the startup animation before showing the PIN screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GerbangAkses(
          keamanan: keamanan,
          pemulihanPin: pemulihan,
          tautanPemulihan: tautan.stream,
          pembangunHalaman: (_, _, _) => const Scaffold(body: Text('Terbuka')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('logo-pembuka')), findsOneWidget);
    expect(find.byKey(const Key('pin-login')), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('logo-pembuka')), findsNothing);
    expect(find.byKey(const Key('pin-login')), findsOneWidget);
  });

  Future<void> tampilkan(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GerbangAkses(
          keamanan: keamanan,
          pemulihanPin: pemulihan,
          tautanPemulihan: tautan.stream,
          pembangunHalaman: (_, _, _) => const Scaffold(body: Text('Terbuka')),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> simpanPinBaru(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('pin-pemulihan-baru')),
      '654321',
    );
    await tester.enterText(
      find.byKey(const Key('pin-pemulihan-konfirmasi')),
      '654321',
    );
    await tester.tap(find.byKey(const Key('simpan-pin-pemulihan')));
    await tester.pumpAndSettle();
  }

  testWidgets('requires a recovery account registered before forgetting PIN', (
    tester,
  ) async {
    await tampilkan(tester);
    await tester.tap(find.byKey(const Key('lupa-pin')));
    await tester.pumpAndSettle();
    expect(find.textContaining('was not connected'), findsOneWidget);
    expect(find.byKey(const Key('pin-pemulihan-baru')), findsNothing);
    expect(await keamanan.verifikasiPin('123456'), isTrue);
  });

  testWidgets('Google verification must succeed before resetting PIN', (
    tester,
  ) async {
    await keamanan.simpanAkunPemulihan(uid: 'uid-1', email: 'user@example.com');
    await tampilkan(tester);
    await tester.tap(find.byKey(const Key('lupa-pin')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pulihkan-pin-google')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Akun tidak cocok'), findsOneWidget);
    expect(find.byKey(const Key('pin-pemulihan-baru')), findsNothing);
    expect(await keamanan.verifikasiPin('123456'), isTrue);

    pemulihan.googleBenar = true;
    await tester.tap(find.byKey(const Key('lupa-pin')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pulihkan-pin-google')));
    await tester.pump(const Duration(seconds: 1));
    await simpanPinBaru(tester);
    expect(await keamanan.verifikasiPin('654321'), isTrue);
    expect(find.text('Terbuka'), findsOneWidget);
  });

  testWidgets('email link requires a request and a valid link', (tester) async {
    await keamanan.simpanAkunPemulihan(uid: 'uid-1', email: 'user@example.com');
    await tampilkan(tester);
    tautan.add(Uri.parse('https://contoh.test/valid'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pin-pemulihan-baru')), findsNothing);
    await tester.tap(find.byKey(const Key('lupa-pin')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pulihkan-pin-email')));
    await tester.pumpAndSettle();
    tautan.add(Uri.parse('https://contoh.test/invalid'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pin-pemulihan-baru')), findsNothing);
    tautan.add(Uri.parse('https://contoh.test/valid'));
    await tester.pump(const Duration(seconds: 1));
    await simpanPinBaru(tester);
    expect(await keamanan.verifikasiPin('654321'), isTrue);
    expect(find.text('Terbuka'), findsOneWidget);
  });

  testWidgets(
    'a requested email link can be pasted when app links do not open',
    (tester) async {
      await keamanan.simpanAkunPemulihan(
        uid: 'uid-1',
        email: 'user@example.com',
      );
      await tampilkan(tester);
      await tester.tap(find.byKey(const Key('lupa-pin')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pulihkan-pin-email')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lupa-pin')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('masukkan-tautan-pemulihan')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('tautan-pemulihan-input')),
        'https://contoh.test/valid',
      );
      await tester.tap(find.byKey(const Key('verifikasi-tautan-pemulihan')));
      await tester.pump(const Duration(seconds: 1));
      await simpanPinBaru(tester);
      expect(await keamanan.verifikasiPin('654321'), isTrue);
    },
  );

  test(
    'changing a PIN or recovery account invalidates pending requests',
    () async {
      await keamanan.simpanAkunPemulihan(
        uid: 'uid-1',
        email: 'user@example.com',
      );
      await keamanan.aturPermintaanPemulihan(true);
      await keamanan.aturPin('654321');
      expect(await keamanan.permintaanPemulihanMenunggu, isFalse);
      await keamanan.aturPermintaanPemulihan(true);
      await keamanan.simpanAkunPemulihan(
        uid: 'uid-2',
        email: 'other@example.com',
      );
      expect(await keamanan.permintaanPemulihanMenunggu, isFalse);
    },
  );
}
