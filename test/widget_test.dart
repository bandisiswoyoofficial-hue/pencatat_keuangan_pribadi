import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pencatat_keuangan_pribadi/services/app_security.dart';
import 'package:pencatat_keuangan_pribadi/screens/about_aplikasi.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:pencatat_keuangan_pribadi/services/google_drive_backup.dart';
import 'package:pencatat_keuangan_pribadi/constants/label_aplikasi.dart';
import 'package:pencatat_keuangan_pribadi/services/layanan_auto_backup.dart';
import 'package:pencatat_keuangan_pribadi/main.dart';
import 'package:pencatat_keuangan_pribadi/services/user_account_service.dart';
import 'package:pencatat_keuangan_pribadi/screens/user_menu.dart';
import 'package:pencatat_keuangan_pribadi/constants/localization.dart' as lokal;

Future<void> _konfirmasiJikaMuncul(WidgetTester tester) async {
  final tombol = find.byKey(const Key('konfirmasi-pembayaran'));
  if (tombol.evaluate().isNotEmpty) {
    await tester.tap(tombol);
    await tester.pumpAndSettle();
  }
}

int? _bacaMaxLines(Widget widget) {
  if (widget is Text) return widget.maxLines;
  if (widget is lokal.Text) return widget.maxLines;
  return null;
}

TextOverflow? _bacaOverflow(Widget widget) {
  if (widget is Text) return widget.overflow;
  if (widget is lokal.Text) return widget.overflow;
  return null;
}

TextAlign? _bacaTextAlign(Widget widget) {
  if (widget is Text) return widget.textAlign;
  if (widget is lokal.Text) return widget.textAlign;
  return null;
}

String? _bacaDataText(Widget widget) {
  if (widget is Text) return widget.data;
  if (widget is lokal.Text) return widget.data;
  return null;
}

TextStyle? _bacaGayaText(Widget widget) {
  if (widget is Text) return widget.style;
  if (widget is lokal.Text) return widget.style;
  return null;
}

String _tanggal(DateTime value) => DateFormat('yyyy-MM-dd').format(value);
String _tanggalLama(DateTime value) => DateFormat('dd MMM yyyy').format(value);

Future<void> _bukaRiwayatJikaPerlu(
  WidgetTester tester,
  DateTime tanggal,
) async {
  final sekarang = DateTime.now();
  if (tanggal.year == sekarang.year && tanggal.month == sekarang.month) return;
  if (tanggal.year != sekarang.year) {
    final tahun = find.byKey(ValueKey('riwayat-tahun-${tanggal.year}'));
    await tester.ensureVisible(tahun);
    await tester.tap(tahun);
    await tester.pumpAndSettle();
  }
  final bulan = find.byKey(
    ValueKey('riwayat-bulan-${DateFormat('yyyy-MM').format(tanggal)}'),
  );
  await tester.ensureVisible(bulan);
  await tester.tap(bulan);
  await tester.pumpAndSettle();
}

double _kontrasWarna(Color a, Color b) {
  final luminansA = a.computeLuminance();
  final luminansB = b.computeLuminance();
  final terang = luminansA > luminansB ? luminansA : luminansB;
  final gelap = luminansA > luminansB ? luminansB : luminansA;
  return (terang + 0.05) / (gelap + 0.05);
}

class _PenyimpananAmanPalsu implements PenyimpananAman {
  final Map<String, String> _nilai = {};

  String? nilai(String kunci) => _nilai[kunci];

  @override
  Future<String?> baca(String kunci) async => _nilai[kunci];

  @override
  Future<void> simpan(String kunci, String nilai) async {
    _nilai[kunci] = nilai;
  }

  @override
  Future<void> hapus(String kunci) async {
    _nilai.remove(kunci);
  }
}

Future<List<int>> _hashPinPalsu(
  String pin,
  List<int> salt,
  int iterations,
) async {
  return [...pin.codeUnits.map((nilai) => nilai ^ 0x55), ...salt];
}

AppSecurityService _keamananPalsu() => AppSecurityService(
  penyimpanan: _PenyimpananAmanPalsu(),
  iterations: 100,
  penghitungHashPin: _hashPinPalsu,
);

class _LayananCadanganGooglePalsu implements LayananCadanganGoogle {
  _LayananCadanganGooglePalsu({this.email = 'pemilik@example.com'});

  String email;
  bool _terhubung = false;
  DateTime? _waktuBackup;
  int jumlahBackup = 0;
  int jumlahPemulihan = 0;
  int jumlahMuatAkun = 0;
  int jumlahMasuk = 0;
  int jumlahMuatWaktu = 0;
  Completer<void>? tungguMuatAkun;

  @override
  bool get tersedia => true;

  @override
  Future<String?> muatAkun() async {
    jumlahMuatAkun++;
    await tungguMuatAkun?.future;
    return _terhubung ? email : null;
  }

  @override
  Future<String?> masuk() async {
    jumlahMasuk++;
    _terhubung = true;
    return email;
  }

  @override
  Future<void> keluar() async {
    _terhubung = false;
  }

  @override
  Future<DateTime?> waktuCadangan() async {
    jumlahMuatWaktu++;
    return _waktuBackup;
  }

  @override
  Future<void> buatCadangan({
    required String uid,
    required Future<void> Function() pastikanAkun,
  }) async {
    jumlahBackup++;
    _waktuBackup = DateTime(2026, 11, 13);
  }

  @override
  Future<void> pulihkanCadangan({
    required String uid,
    required Future<void> Function() pastikanAkun,
  }) async {
    jumlahPemulihan++;
  }
}

class _LayananAkunPalsu implements LayananAkunPengguna {
  _LayananAkunPalsu({bool masuk = true}) : profil = masuk ? _profil : null;

  static const _profil = ProfilPengguna(
    uid: 'uid-pemilik',
    nama: 'Pemilik',
    email: 'pemilik@example.com',
    nomorTelepon: '',
  );
  ProfilPengguna? profil;

  @override
  bool get tersedia => true;
  @override
  Future<ProfilPengguna?> muatProfil() async => profil;
  @override
  Future<({String uid, String email})?> identitasGoogle() async {
    final akun = profil;
    return akun == null ? null : (uid: akun.uid, email: akun.email);
  }

  @override
  Future<ProfilPengguna?> masukDenganGoogle() async => profil = _profil;
  @override
  Future<ProfilPengguna> simpanProfil({
    required String uid,
    String? nama,
    String? nomorTelepon,
  }) async => profil!;
  @override
  Future<void> keluar() async => profil = null;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  for (final (bahasa, hutang, piutang) in [
    ('id', 'Hutang', 'Piutang'),
    ('en', 'Debt', 'Receivable'),
  ]) {
    testWidgets('automatic debt cash flow shows the category in $bahasa', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'pengaturan_bahasa': bahasa});
      await tester.pumpWidget(
        AplikasiKeuangan(
          keamanan: _keamananPalsu(),
          muatTransaksi: () async => [
            {
              'id': 1,
              'judul': 'Pinjaman',
              'jenis': 'pemasukan',
              'nominal': 100,
              'tanggal': _tanggal(DateTime.now()),
              'kategori': 'Hutang',
              'kategori_ikon': 'receipt_long',
              'is_arus_kas_hutang': 1,
            },
            {
              'id': 2,
              'judul': 'Piutang otomatis',
              'jenis': 'pengeluaran',
              'nominal': 50,
              'tanggal': _tanggal(DateTime.now()),
              'kategori': 'Piutang',
              'kategori_ikon': 'receipt_long',
              'is_arus_kas_hutang': 1,
            },
            {
              'id': 3,
              'judul': 'Manual',
              'jenis': 'pengeluaran',
              'nominal': 20,
              'tanggal': _tanggal(DateTime.now()),
              'kategori': 'Hutang/Piutang',
              'is_arus_kas_hutang': 0,
            },
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arus Kas'));
      await tester.pumpAndSettle();
      final otomatis = find.byKey(const ValueKey('transaksi-harian-1'));
      final otomatisPiutang = find.byKey(const ValueKey('transaksi-harian-2'));
      final manual = find.byKey(const ValueKey('transaksi-harian-3'));
      expect(
        find.descendant(of: otomatis, matching: find.text(hutang)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: otomatisPiutang, matching: find.text(piutang)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: manual, matching: find.text('Hutang/Piutang')),
        findsOneWidget,
      );
      await tester.tap(otomatis);
      await tester.pumpAndSettle();
      expect(find.text(hutang), findsWidgets);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(otomatisPiutang);
      await tester.pumpAndSettle();
      expect(find.text(piutang), findsWidgets);
    });
  }

  testWidgets('shows the dashboard and switches tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Laporan'), findsOneWidget);
    expect(find.text('Saldo Bersih Periode'), findsNothing);
    expect(find.byKey(const Key('grafik-lingkar-arus-kas')), findsOneWidget);
    expect(find.byKey(const Key('menu-pengguna-avatar')), findsOneWidget);
    expect(find.byKey(const Key('label-periode-bulan')), findsOneWidget);
    expect(find.byKey(const Key('pilih-periode-laporan')), findsNothing);
    expect(find.text('Hutang'), findsOneWidget);

    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    expect(find.text('Arus Kas Harian'), findsOneWidget);

    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();

    expect(find.text('Hutang & Piutang'), findsOneWidget);
    expect(find.text('Hutang'), findsNWidgets(3));
    expect(find.text('Piutang'), findsNWidgets(2));
    expect(
      tester.getBottomLeft(find.byKey(const Key('total-hutang-piutang'))).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(find.byKey(const Key('kartu-grafik-pelunasan'))).dy,
      ),
    );
    expect(find.text('Hutang Belum Lunas'), findsNothing);
    expect(find.text('Piutang Belum Lunas'), findsNothing);

    await tester.tap(find.text('Rekening'));
    await tester.pumpAndSettle();
    expect(find.text('Kas'), findsOneWidget);
    expect(find.text('Saldo: Rp 0'), findsOneWidget);
    expect(find.byKey(const Key('buka-transfer')), findsOneWidget);

    expect(find.byKey(const ValueKey('ubah-saldo-awal-1')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('rekening-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('aksi-ubah-nama-rekening')), findsOneWidget);
    expect(find.byKey(const Key('aksi-hapus-rekening')), findsOneWidget);
    await tester.tap(find.byKey(const Key('aksi-saldo-awal-rekening')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ubah-saldo-awal-rekening')), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('rekening-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('aksi-ubah-nama-rekening')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nama-rekening-ubah')), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller?.text == 'Kas',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('rekening-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('aksi-hapus-rekening')));
    await tester.pumpAndSettle();
    expect(find.text('Rekening "Kas" akan dihapus.'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('tambah-rekening')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saldo-awal-rekening')), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
  });

  for (final (width, ukuranTeks) in [(320.0, 'large'), (360.0, 'normal')]) {
    testWidgets('keeps navigation labels on one line at $width px', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'pengaturan_ukuran_teks': ukuranTeks,
      });
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => [],
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      final navigation = find.byType(NavigationBar);
      const labels = ['Dashboard', 'Arus Kas', 'Hutang', 'Rekening'];

      for (var index = 0; index < labels.length; index++) {
        final label = find.descendant(
          of: navigation,
          matching: find.text(labels[index]),
        );
        expect(label, findsOneWidget);
        final richTextFinder = find.descendant(
          of: label,
          matching: find.byType(RichText),
        );
        final paragraph = tester.renderObject<RenderParagraph>(richTextFinder);
        final richText = tester.widget<RichText>(richTextFinder);
        final painter = TextPainter(
          text: richText.text,
          textDirection:
              richText.textDirection ??
              Directionality.of(tester.element(label)),
          textScaler: richText.textScaler,
          locale: richText.locale,
        )..layout(maxWidth: paragraph.size.width);
        expect(painter.computeLineMetrics(), hasLength(1));
        painter.dispose();
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(
          tester.getSize(label).width,
          lessThanOrEqualTo(tester.getSize(navigation).width / labels.length),
        );
        if (width >= 360 || index == 0 || index == 2) {
          await tester.tap(label);
          await tester.pumpAndSettle();
          expect(tester.widget<NavigationBar>(navigation).selectedIndex, index);
        }
      }
    });
  }

  for (final tema in ['light', 'dark']) {
    testWidgets('user headers match the main header in $tema theme', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({'pengaturan_tema': tema});
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => [],
          keamanan: _keamananPalsu(),
          layananAkunPengguna: _LayananAkunPalsu(masuk: false),
        ),
      );
      await tester.pumpAndSettle();
      final warnaHeader = tester
          .widget<AppBar>(find.byType(AppBar))
          .backgroundColor;
      final posisiIkon = tester
          .getTopLeft(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.byIcon(Icons.bar_chart),
            ),
          )
          .dx;
      final posisiJudul = tester.getTopLeft(find.text('Dashboard Laporan')).dx;
      await tester.tap(find.byKey(const Key('menu-pengguna')));
      await tester.pumpAndSettle();
      expect(find.byType(BackButton), findsNothing);
      expect(
        tester.getTopLeft(find.text('Pengguna')).dx,
        closeTo(posisiJudul, 0.1),
      );
      expect(
        tester
            .getTopLeft(
              find.descendant(
                of: find.byType(AppBar),
                matching: find.byIcon(Icons.person_outline),
              ),
            )
            .dx,
        closeTo(posisiIkon, 0.1),
      );
      expect(
        tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
        warnaHeader,
      );
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.person_outline),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('menu-data-pengguna')));
      await tester.pumpAndSettle();
      expect(find.byType(BackButton), findsNothing);
      expect(
        tester.getTopLeft(find.text('Data pengguna')).dx,
        closeTo(posisiJudul, 0.1),
      );
      expect(
        tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
        warnaHeader,
      );
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.person_outline),
        ),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Pengguna'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Dashboard Laporan'), findsOneWidget);
    });

    testWidgets('colored navigation icons remain legible in $tema theme', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({'pengaturan_tema': tema});
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => [],
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      final navigation = find.byType(NavigationBar);
      const icons = [
        Icons.bar_chart,
        Icons.account_balance_wallet,
        Icons.handshake,
        Icons.account_balance,
      ];
      const labels = ['Dashboard', 'Arus Kas', 'Hutang', 'Rekening'];

      for (var selected = 0; selected < icons.length; selected++) {
        await tester.tap(
          find.descendant(
            of: navigation,
            matching: find.text(labels[selected]),
          ),
        );
        await tester.pumpAndSettle();
        final scheme = Theme.of(tester.element(navigation)).colorScheme;
        final colors = <Color>{};
        for (var index = 0; index < icons.length; index++) {
          final icon = tester.widget<Icon>(
            find.descendant(
              of: navigation,
              matching: find.byIcon(icons[index]),
            ),
          );
          final color = icon.color!;
          colors.add(color);
          final background = index == selected
              ? scheme.secondaryContainer
              : scheme.surfaceContainer;
          expect(_kontrasWarna(color, background), greaterThanOrEqualTo(3));
        }
        expect(colors, hasLength(4));
      }

      final appBar = tester.widget<AppBar>(find.byType(AppBar).first);
      final menu = tester.widget<IconButton>(
        find.byKey(const Key('menu-pengguna')),
      );
      expect(
        _kontrasWarna(menu.color!, appBar.backgroundColor!),
        greaterThanOrEqualTo(3),
      );
    });

    testWidgets('category icons use distinct legible colors in $tema theme', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'pengaturan_tema': tema});
      final categories = ['Makanan & Minuman', 'Transportasi', 'Belanja'];
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => [
            for (var i = 0; i < categories.length; i++)
              {
                'id': i + 1,
                'judul': 'Catatan $i',
                'nominal': 100,
                'jenis': 'pengeluaran',
                'kategori': categories[i],
                'tanggal': _tanggal(DateTime.now()),
              },
          ],
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arus Kas'));
      await tester.pumpAndSettle();
      final colors = <Color>{};
      for (var i = 1; i <= categories.length; i++) {
        final card = find.byKey(ValueKey('transaksi-harian-$i'));
        final avatar = tester.widget<CircleAvatar>(
          find.descendant(of: card, matching: find.byType(CircleAvatar)),
        );
        colors.add(avatar.backgroundColor!);
        final icon = tester.widget<Icon>(
          find.descendant(of: card, matching: find.byType(Icon)).first,
        );
        expect(
          _kontrasWarna(icon.color!, avatar.backgroundColor!),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(colors, hasLength(categories.length));
    });
  }

  testWidgets('system back returns from the user menu to the dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
        layananAkunPengguna: _LayananAkunPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    expect(find.text('Pengguna'), findsOneWidget);
    expect(find.byKey(const Key('menu-notifikasi-transaksi')), findsOneWidget);

    await tester.tap(find.byKey(const Key('menu-data-pengguna')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu-pengaturan-keamanan')),
      100,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('daftar-data-pengguna')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengaturan-keamanan')));
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan keamanan'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Data pengguna'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Pengguna'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Dashboard Laporan'), findsOneWidget);
    expect(find.text('Pengguna'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Dashboard Laporan'), findsOneWidget);
  });

  testWidgets('enables notification import only after consent', (
    WidgetTester tester,
  ) async {
    const channel = MethodChannel(
      'com.example.pencatat_keuangan_pribadi/notifikasi',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var aktif = false;
    var bukaPengaturan = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'memilikiAksesNotifikasi':
          return false;
        case 'imporNotifikasiAktif':
          return aktif;
        case 'aturImporNotifikasi':
          final args = call.arguments;
          if (args is! Map || args['aktif'] is! bool) {
            throw ArgumentError('Invalid notification status');
          }
          aktif = args['aktif'] as bool;
          return null;
        case 'bukaPengaturanAksesNotifikasi':
          bukaPengaturan++;
          return null;
        default:
          throw MissingPluginException('Unexpected method: ${call.method}');
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-notifikasi-transaksi')));
    await tester.pumpAndSettle();
    final sakelar = find.byKey(const Key('aktifkan-baca-notifikasi'));
    await tester.tap(sakelar);
    await tester.pumpAndSettle();
    expect(find.text('Izinkan pembacaan notifikasi?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(aktif, isFalse);
    expect(bukaPengaturan, 0);

    await tester.tap(sakelar);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();
    expect(aktif, isTrue);
    expect(bukaPengaturan, 1);
    expect(tester.widget<SwitchListTile>(sakelar).value, isTrue);

    await tester.tap(sakelar);
    await tester.pumpAndSettle();
    expect(aktif, isFalse);
    expect(tester.widget<SwitchListTile>(sakelar).value, isFalse);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('manages notification rules with validation and confirmation', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const channel = MethodChannel(
      'com.example.pencatat_keuangan_pribadi/notifikasi',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final rules = <Map<String, String>>[];
    var failLoad = true;
    var failAppLoad = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'memilikiAksesNotifikasi':
        case 'imporNotifikasiAktif':
          return true;
        case 'ambilAturanNotifikasi':
          if (failLoad) {
            failLoad = false;
            throw PlatformException(code: 'ERROR', message: 'Gagal memuat.');
          }
          return rules;
        case 'ambilAplikasiTerpasang':
          if (failAppLoad) {
            failAppLoad = false;
            throw PlatformException(
              code: 'ERROR',
              message: 'Daftar aplikasi gagal dimuat.',
            );
          }
          return [
            {
              'nama': 'Aplikasi lain',
              'packageName': 'com.example.other',
              'keuangan': false,
            },
            {
              'nama': 'GoPay',
              'packageName': 'com.gojek.gopay',
              'keuangan': true,
            },
            {
              'nama': 'BRImo',
              'packageName': 'id.co.bri.brimo',
              'keuangan': true,
            },
          ];
        case 'tambahAturanNotifikasi':
          final args = call.arguments as Map;
          rules.add({
            'id': '1',
            'packageName': args['packageName'] as String,
            'keyword': args['keyword'] as String,
            'direction': args['direction'] as String,
          });
          return rules;
        case 'ubahAturanNotifikasi':
          final args = call.arguments as Map;
          final index = rules.indexWhere((item) => item['id'] == args['id']);
          rules[index] = {
            'id': args['id'] as String,
            'packageName': args['packageName'] as String,
            'keyword': args['keyword'] as String,
            'direction': args['direction'] as String,
          };
          return rules;
        case 'hapusAturanNotifikasi':
          final args = call.arguments as Map;
          rules.removeWhere((item) => item['id'] == args['id']);
          return rules;
        default:
          throw MissingPluginException('Unexpected method: ${call.method}');
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('menu-notifikasi-transaksi')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-notifikasi-transaksi')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('menu-aturan-notifikasi')));
    await tester.tap(find.byKey(const Key('menu-aturan-notifikasi')));
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada aturan notifikasi.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tambah-aturan-notifikasi')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('simpan-aturan-notifikasi')),
    );
    await tester.tap(find.byKey(const Key('simpan-aturan-notifikasi')));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan nama package yang valid.'), findsOneWidget);
    expect(find.text('Masukkan kata kunci.'), findsOneWidget);
    expect(find.text('Pilih jenis transaksi.'), findsOneWidget);
    expect(rules, isEmpty);

    await tester.enterText(
      find.byKey(const Key('package-aturan-notifikasi')),
      'com.example.manual',
    );
    await tester.ensureVisible(
      find.byKey(const Key('pilih-aplikasi-notifikasi')),
    );
    await tester.tap(find.byKey(const Key('pilih-aplikasi-notifikasi')));
    await tester.pumpAndSettle();
    expect(find.text('Daftar aplikasi gagal dimuat.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Kemungkinan aplikasi keuangan'), findsOneWidget);
    expect(find.text('Aplikasi lainnya'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('BRImo')).dy,
      lessThan(tester.getTopLeft(find.text('Aplikasi lain')).dy),
    );
    await tester.enterText(
      find.byKey(const Key('cari-aplikasi-notifikasi')),
      'tidak ada',
    );
    await tester.pumpAndSettle();
    expect(find.text('Aplikasi tidak ditemukan.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('cari-aplikasi-notifikasi')),
      'brimo',
    );
    await tester.pumpAndSettle();
    expect(find.text('GoPay'), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('aplikasi-notifikasi-id.co.bri.brimo')),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const Key('package-aturan-notifikasi')),
          )
          .controller!
          .text,
      'id.co.bri.brimo',
    );
    await tester.enterText(
      find.byKey(const Key('kata-kunci-aturan-notifikasi')),
      'masuk ke rekening',
    );
    await tester.ensureVisible(
      find.byKey(const Key('jenis-aturan-notifikasi')),
    );
    await tester.tap(find.byKey(const Key('jenis-aturan-notifikasi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pemasukan').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('simpan-aturan-notifikasi')),
    );
    await tester.tap(find.byKey(const Key('simpan-aturan-notifikasi')));
    await tester.pumpAndSettle();
    expect(rules.single['direction'], 'pemasukan');
    expect(rules.single['packageName'], 'id.co.bri.brimo');
    expect(find.text('masuk ke rekening'), findsOneWidget);

    rules.add({
      'id': '2',
      'packageName': 'com.example.other',
      'keyword': 'aturan lain',
      'direction': 'pengeluaran',
    });
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('menu-aturan-notifikasi')));
    await tester.tap(find.byKey(const Key('menu-aturan-notifikasi')));
    await tester.pumpAndSettle();
    expect(find.text('masuk ke rekening'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ubah-aturan-notifikasi-1')));
    await tester.pumpAndSettle();
    expect(find.text('Ubah aturan notifikasi'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const Key('package-aturan-notifikasi')),
          )
          .controller!
          .text,
      'id.co.bri.brimo',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const Key('kata-kunci-aturan-notifikasi')),
          )
          .controller!
          .text,
      'masuk ke rekening',
    );
    expect(find.text('Pemasukan'), findsWidgets);
    await tester.enterText(
      find.byKey(const Key('kata-kunci-aturan-notifikasi')),
      'tidak disimpan',
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(rules.first['keyword'], 'masuk ke rekening');

    await tester.tap(find.byKey(const ValueKey('aturan-notifikasi-1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('package-aturan-notifikasi')),
      'com.example.baru',
    );
    await tester.enterText(
      find.byKey(const Key('kata-kunci-aturan-notifikasi')),
      'pembayaran berhasil',
    );
    await tester.ensureVisible(
      find.byKey(const Key('jenis-aturan-notifikasi')),
    );
    await tester.tap(find.byKey(const Key('jenis-aturan-notifikasi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengeluaran').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('simpan-aturan-notifikasi')),
    );
    await tester.tap(find.byKey(const Key('simpan-aturan-notifikasi')));
    await tester.pumpAndSettle();
    expect(rules.first, {
      'id': '1',
      'packageName': 'com.example.baru',
      'keyword': 'pembayaran berhasil',
      'direction': 'pengeluaran',
    });
    expect(rules.last['keyword'], 'aturan lain');
    expect(find.text('pembayaran berhasil'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('hapus-aturan-notifikasi-1')),
    );
    await tester.tap(find.byKey(const ValueKey('hapus-aturan-notifikasi-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(rules, hasLength(2));
    await tester.tap(find.byKey(const ValueKey('hapus-aturan-notifikasi-1')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('konfirmasi-hapus-aturan-notifikasi')),
    );
    await tester.pumpAndSettle();
    expect(rules.single['id'], '2');
    expect(find.text('aturan lain'), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('uses editable labels in navigation and profile forms', (
    tester,
  ) async {
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
        layananAkunPengguna: _LayananAkunPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    final destination = tester
        .widgetList<NavigationDestination>(find.byType(NavigationDestination))
        .first;
    expect(destination.label, labelAplikasi['Navigasi: Dashboard']!.id);
    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-data-pengguna')));
    await tester.pumpAndSettle();
    final nomor = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('nomor-telepon-pengguna')),
        matching: find.byType(TextField),
      ),
    );
    expect(
      nomor.decoration!.labelText,
      labelAplikasi['Profil: Nomor telepon']!.id,
    );
  });

  testWidgets('reports when app version cannot be loaded', (tester) async {
    const channel = MethodChannel('dev.fluttercommunity.plus/package_info');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'unavailable');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const MaterialApp(home: HalamanAboutAplikasi()));
    await tester.pumpAndSettle();
    expect(find.text('Failed to load app version.'), findsOneWidget);
  });

  for (final tema in ['light', 'dark']) {
    testWidgets('shop mode card matches user menu in $tema theme', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'pengaturan_tema': tema});
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => [],
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu-pengguna')));
      await tester.pumpAndSettle();

      final modeToko = find.byKey(const Key('mode-toko'));
      final tampilan = find.byKey(const Key('menu-pengaturan-tampilan'));
      Card kartu(Finder child) => tester.widget<Card>(
        find.ancestor(of: child, matching: find.byType(Card)).first,
      );
      final kartuToko = kartu(modeToko);
      final kartuTampilan = kartu(tampilan);
      final warna = Theme.of(tester.element(modeToko)).colorScheme;
      expect(
        warna.brightness,
        tema == 'dark' ? Brightness.dark : Brightness.light,
      );
      expect(kartuToko.color, warna.surfaceContainerLow);
      expect(kartuToko.color, kartuTampilan.color);
      expect(kartuToko.margin, kartuTampilan.margin);
      expect(kartuToko.shape, kartuTampilan.shape);
      final switchTile = tester.widget<SwitchListTile>(modeToko);
      final menuTile = tester.widget<ListTile>(tampilan);
      final ikonToko = switchTile.secondary! as Container;
      final ikonTampilan = menuTile.leading! as Container;
      expect(
        (ikonToko.decoration! as BoxDecoration).color,
        (ikonTampilan.decoration! as BoxDecoration).color,
      );
      expect((ikonToko.child! as Icon).color, warna.onSecondaryContainer);
    });
  }

  testWidgets('shows app information from the user menu', (
    WidgetTester tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Pencatat Keuangan',
      packageName: 'com.sah_project_one',
      version: '3.0.0',
      buildNumber: '3',
      buildSignature: '',
    );
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu-about-aplikasi')),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Tentang Aplikasi'), findsOneWidget);
    await tester.tap(find.byKey(const Key('menu-about-aplikasi')));
    await tester.pumpAndSettle();

    expect(find.text('Tentang Aplikasi'), findsOneWidget);
    expect(find.text(namaAplikasi), findsOneWidget);
    expect(find.text(keteranganAplikasi), findsOneWidget);
    expect(find.text('Versi 3.0.0 (Build 3)'), findsOneWidget);
    expect(find.text(labelAplikasi['Rilis update']!.id), findsOneWidget);
    expect(
      find.text(
        tanggalRilisUpdate.isEmpty
            ? labelAplikasi['Belum diisi']!.id
            : tanggalRilisUpdate,
      ),
      findsOneWidget,
    );
    expect(find.text(labelAplikasi['Saran & kritik']!.id), findsOneWidget);
    expect(find.text(emailSaranKritik), findsOneWidget);
    expect(find.text('Pembaruan utama versi 3.0.0'), findsOneWidget);
    expect(find.text('Penambahan'), findsOneWidget);
    expect(find.text('Perbaikan'), findsOneWidget);
    expect(
      find.text(
        'Katalog produk digital dan fisik, stok, restock, dan pencatatan biaya kulakan.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Pembatalan formulir dan pengubahan penjualan dengan jumlah lebih dari satu diperbaiki.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows About release and feedback labels in English', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Pencatat Keuangan',
      packageName: 'com.sah_project_one',
      version: '3.0.0',
      buildNumber: '3',
      buildSignature: '',
    );
    tester.view.physicalSize = const Size(320, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: HalamanAboutAplikasi()));
    await tester.pumpAndSettle();

    expect(find.text('About Aplikasi'), findsOneWidget);
    expect(find.text('Version 3.0.0 (Build 3)'), findsOneWidget);
    expect(find.text(labelAplikasi['Rilis update']!.en), findsOneWidget);
    expect(
      find.text(
        tanggalRilisUpdate.isEmpty
            ? labelAplikasi['Belum diisi']!.en
            : tanggalRilisUpdate,
      ),
      findsOneWidget,
    );
    expect(find.text(labelAplikasi['Saran & kritik']!.en), findsOneWidget);
    expect(find.text(emailSaranKritik), findsOneWidget);
    expect(find.text('Highlights in version 3.0.0'), findsOneWidget);
    expect(find.text('Added'), findsOneWidget);
    expect(find.text('Fixed'), findsOneWidget);
    expect(
      find.text(
        'Digital and physical product catalog, stock, restocking, and inventory purchase expenses.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Fixed form cancellation and editing sales with quantities greater than one.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the English About label in the user menu', (tester) async {
    SharedPreferences.setMockInitialValues({'pengaturan_bahasa': 'en'});
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu-about-aplikasi')),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('About Aplikasi'), findsOneWidget);
    await tester.tap(find.byKey(const Key('menu-about-aplikasi')));
    await tester.pumpAndSettle();
    expect(find.text('About Aplikasi'), findsOneWidget);
  });

  testWidgets('truncates descriptions to one line for every transaction type', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    const keteranganPanjang =
        'Keterangan transaksi yang sangat panjang agar terpotong satu baris';
    final tanggal = _tanggal(DateTime.now());
    final transaksi = [
      for (final (id, jenis) in [
        (1, 'pemasukan'),
        (2, 'pengeluaran'),
        (3, 'hutang'),
        (4, 'piutang'),
      ])
        {
          'id': id,
          'judul': keteranganPanjang,
          'nominal': 1000,
          'jenis': jenis,
          'rekening_id': jenis == 'pemasukan' || jenis == 'pengeluaran'
              ? 1
              : null,
          'kategori': 'Lainnya',
          'nama_orang': 'Budi',
          'tanggal': tanggal,
          'lunas': 0,
          'total_terbayar': 0,
        },
    ];

    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transaksi,
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    final kartuPertama = find.descendant(
      of: find.byKey(const ValueKey('transaksi-harian-1')),
      matching: find.byType(InkWell),
    );
    final kartuKedua = find.descendant(
      of: find.byKey(const ValueKey('transaksi-harian-2')),
      matching: find.byType(InkWell),
    );
    expect(
      tester.getTopLeft(kartuKedua).dy - tester.getBottomLeft(kartuPertama).dy,
      4,
    );
    expect(tester.getSize(kartuPertama).height, lessThanOrEqualTo(56));
    for (final id in [1, 2]) {
      final kartu = find.byKey(ValueKey('transaksi-harian-$id'));
      final keterangan = find.descendant(
        of: kartu,
        matching: find.text(keteranganPanjang),
      );
      final teks = tester.widget(keterangan);
      expect(_bacaMaxLines(teks), 1);
      expect(_bacaOverflow(teks), TextOverflow.ellipsis);
      final nominalFinder = find.byKey(
        ValueKey('nominal-transaksi-harian-$id'),
      );
      final nominal = tester.widget(nominalFinder);
      expect(_bacaMaxLines(nominal), 1);
      final kategori = find.descendant(
        of: kartu,
        matching: find.text('Lainnya'),
      );
      final ikon = find.descendant(
        of: kartu,
        matching: find.byType(CircleAvatar),
      );
      expect(_bacaTextAlign(tester.widget(kategori)), TextAlign.right);
      expect(_bacaTextAlign(teks), TextAlign.right);
      expect(_bacaTextAlign(nominal), TextAlign.right);
      expect(
        tester.getTopRight(kategori).dx,
        lessThan(tester.getTopLeft(ikon).dx),
      );
      expect(
        tester.getTopRight(keterangan).dx,
        lessThan(tester.getTopLeft(ikon).dx),
      );
      expect(
        tester.getTopRight(nominalFinder).dx,
        lessThan(tester.getTopLeft(ikon).dx),
      );
      expect(
        tester.getTopRight(keterangan).dx,
        tester.getTopRight(kategori).dx,
      );
      expect(
        tester.getTopRight(nominalFinder).dx,
        tester.getTopRight(kategori).dx,
      );
      expect(
        tester.getTopLeft(nominalFinder).dy,
        greaterThan(tester.getTopLeft(keterangan).dy),
      );
      expect(
        _bacaDataText(
          tester.widget(find.byKey(ValueKey('hari-transaksi-harian-$id'))),
        ),
        DateFormat('EEEE', 'id_ID').format(DateTime.now()),
      );
      expect(
        _bacaMaxLines(
          tester.widget(find.byKey(ValueKey('tanggal-transaksi-harian-$id'))),
        ),
        1,
      );
      final kotak = find.byKey(ValueKey('kotak-tanggal-transaksi-harian-$id'));
      final hari = find.byKey(ValueKey('hari-transaksi-harian-$id'));
      final bulanTahun = find.byKey(
        ValueKey('bulan-tahun-transaksi-harian-$id'),
      );
      expect(
        _bacaDataText(
          tester.widget(find.byKey(ValueKey('tanggal-transaksi-harian-$id'))),
        ),
        DateFormat('dd', 'id_ID').format(DateTime.now()),
      );
      expect(
        _bacaDataText(tester.widget(bulanTahun)),
        DateFormat('MMM yyyy', 'id_ID').format(DateTime.now()).toUpperCase(),
      );
      expect(
        tester.getTopLeft(hari).dy,
        lessThan(tester.getTopLeft(bulanTahun).dy),
      );
      expect(
        tester.getTopRight(kotak).dx,
        lessThan(tester.getTopLeft(bulanTahun).dx),
      );
      expect(
        tester.getTopRight(bulanTahun).dx,
        lessThan(tester.getTopLeft(keterangan).dx),
      );
      expect(tester.getSize(kotak), const Size(40, 40));
      final angkaTanggal = tester.widget<lokal.Text>(
        find.byKey(ValueKey('tanggal-transaksi-harian-$id')),
      );
      expect(angkaTanggal.style?.fontSize, greaterThanOrEqualTo(20));
    }

    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-hutang')));
    await tester.pumpAndSettle();
    for (final id in [3]) {
      final kartu = find.byKey(ValueKey('hutang-piutang-$id'));
      final keterangan = find.descendant(
        of: kartu,
        matching: find.text(keteranganPanjang),
      );
      final teks = tester.widget(keterangan);
      expect(_bacaMaxLines(teks), 1);
      expect(_bacaOverflow(teks), TextOverflow.ellipsis);
    }
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang')));
    await tester.pumpAndSettle();
    final kartuPiutang = find.byKey(const ValueKey('hutang-piutang-4'));
    expect(
      find.descendant(of: kartuPiutang, matching: find.text(keteranganPanjang)),
      findsOneWidget,
    );
  });

  testWidgets('limits monthly dashboard descriptions and amounts', (
    WidgetTester tester,
  ) async {
    final tanggal = _tanggal(DateTime.now());
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Keterangan transaksi yang sangat panjang',
            'nominal': 123456789012,
            'jenis': 'pengeluaran',
            'rekening_id': 1,
            'kategori': 'Lainnya',
            'tanggal': tanggal,
          },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    final keterangan = tester.widget(
      find.byKey(const ValueKey('label-ringkasan-bulan-0')),
    );
    final nominal = tester.widget(
      find.byKey(const ValueKey('nominal-ringkasan-bulan-0')),
    );
    expect(_bacaDataText(keterangan)!.length, lessThanOrEqualTo(20));
    expect(_bacaMaxLines(keterangan), 1);
    expect(_bacaDataText(nominal)!.length, lessThanOrEqualTo(10));
    expect(_bacaMaxLines(nominal), 1);
  });

  testWidgets('formats transaction dates for narrow screens and English', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'pengaturan_bahasa': 'en'});
    final tanggal = DateTime(DateTime.now().year, DateTime.now().month, 13);
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          for (final (id, tanggal) in [
            (1, _tanggal(tanggal)),
            (2, _tanggalLama(tanggal)),
            (3, 'tanggal tidak valid'),
          ])
            {
              'id': id,
              'judul': 'Keterangan transaksi',
              'nominal': 1000,
              'jenis': 'pengeluaran',
              'rekening_id': 1,
              'kategori': 'Lainnya',
              'tanggal': tanggal,
            },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();

    for (final id in [1, 2]) {
      expect(
        _bacaDataText(
          tester.widget(find.byKey(ValueKey('tanggal-transaksi-harian-$id'))),
        ),
        '13',
      );
      expect(
        _bacaDataText(
          tester.widget(find.byKey(ValueKey('hari-transaksi-harian-$id'))),
        ),
        DateFormat('EEEE', 'en').format(tanggal),
      );
      expect(
        _bacaDataText(
          tester.widget(
            find.byKey(ValueKey('bulan-tahun-transaksi-harian-$id')),
          ),
        ),
        DateFormat('MMM yyyy', 'en').format(tanggal).toUpperCase(),
      );
    }
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(const ValueKey('bulan-tahun-transaksi-harian-3')),
        ),
      ),
      'tanggal tidak valid',
    );
    expect(
      find.byKey(const ValueKey('kotak-tanggal-transaksi-harian-3')),
      findsNothing,
    );
  });

  testWidgets('groups daily history with exclusive year and month accordions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sekarang = DateTime.now();
    final lalu = DateTime(sekarang.year - 1, 12, 1);
    final tahunLama = sekarang.year - 2;
    final bulanKey = DateFormat('yyyy-MM').format(lalu);
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [
          for (final (id, tanggal, jenis, nominal) in [
            (1, sekarang, 'pemasukan', 100),
            (2, lalu, 'pemasukan', 12000),
            (3, lalu, 'pengeluaran', 3000),
            (4, DateTime(tahunLama, 11), 'pemasukan', 7000),
            (5, DateTime(tahunLama, 2), 'pengeluaran', 2000),
          ])
            {
              'id': id,
              'judul': 'Transaksi $id',
              'nominal': nominal,
              'jenis': jenis,
              'rekening_id': 1,
              'kategori': 'Lainnya',
              'tanggal': _tanggal(tanggal),
            },
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();

    final tahunLalu = find.byKey(ValueKey('riwayat-tahun-${lalu.year}'));
    final tahunTua = find.byKey(ValueKey('riwayat-tahun-$tahunLama'));
    final bulanLalu = find.byKey(ValueKey('riwayat-bulan-$bulanKey'));
    final november = find.byKey(ValueKey('riwayat-bulan-$tahunLama-11'));
    final februari = find.byKey(ValueKey('riwayat-bulan-$tahunLama-02'));
    expect(find.byKey(const ValueKey('transaksi-harian-1')), findsOneWidget);
    if (lalu.year != sekarang.year) {
      expect(
        find.byKey(ValueKey('riwayat-tahun-${sekarang.year}')),
        findsNothing,
      );
    }
    expect(
      tester.getTopLeft(tahunLalu).dy,
      lessThan(tester.getTopLeft(tahunTua).dy),
    );
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsNothing);
    expect(bulanLalu, findsNothing);
    expect(
      find.descendant(
        of: tahunLalu,
        matching: find.textContaining('Jumlah transaksi:'),
      ),
      findsNothing,
    );

    await tester.tap(tahunLalu);
    await tester.pumpAndSettle();
    for (final teks in [
      'Jumlah transaksi: 2',
      'Masuk: Rp 12.000',
      'Keluar: Rp 3.000',
    ]) {
      expect(
        find.descendant(of: tahunLalu, matching: find.text(teks)),
        findsOneWidget,
      );
    }
    expect(bulanLalu, findsOneWidget);
    expect(
      find.descendant(
        of: bulanLalu,
        matching: find.textContaining('Jumlah transaksi:'),
      ),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsNothing);
    await tester.tap(bulanLalu);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('transaksi-harian-3')), findsOneWidget);
    for (final teks in [
      'Jumlah transaksi: 2',
      'Masuk: Rp 12.000',
      'Keluar: Rp 3.000',
    ]) {
      expect(
        find.descendant(of: bulanLalu, matching: find.text(teks)),
        findsOneWidget,
      );
    }
    for (final header in [tahunLalu, bulanLalu]) {
      final jumlah = find.descendant(
        of: header,
        matching: find.text('Jumlah transaksi: 2'),
      );
      final masuk = find.descendant(
        of: header,
        matching: find.text('Masuk: Rp 12.000'),
      );
      final keluar = find.descendant(
        of: header,
        matching: find.text('Keluar: Rp 3.000'),
      );
      expect(tester.getTopLeft(jumlah).dx, tester.getTopLeft(masuk).dx);
      expect(tester.getTopLeft(jumlah).dx, tester.getTopLeft(keluar).dx);
      for (final ikon in [
        Icons.receipt_long_outlined,
        Icons.arrow_downward,
        Icons.arrow_upward,
      ]) {
        expect(
          find.descendant(of: header, matching: find.byIcon(ikon)),
          findsOneWidget,
        );
      }
    }

    await tester.tap(bulanLalu);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: bulanLalu,
        matching: find.textContaining('Jumlah transaksi:'),
      ),
      findsNothing,
    );
    await tester.tap(bulanLalu);
    await tester.pumpAndSettle();

    await tester.ensureVisible(tahunTua);
    await tester.tap(tahunTua);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: tahunLalu,
        matching: find.textContaining('Jumlah transaksi:'),
      ),
      findsNothing,
    );
    expect(bulanLalu, findsNothing);
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsNothing);
    expect(
      tester.getTopLeft(november).dy,
      lessThan(tester.getTopLeft(februari).dy),
    );
    await tester.tap(november);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('transaksi-harian-4')), findsOneWidget);
    await tester.tap(februari);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: november,
        matching: find.textContaining('Jumlah transaksi:'),
      ),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('transaksi-harian-4')), findsNothing);
    expect(find.byKey(const ValueKey('transaksi-harian-5')), findsOneWidget);
    await tester.tap(tahunLalu);
    await tester.pumpAndSettle();
    expect(bulanLalu, findsOneWidget);
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsNothing);
    await tester.tap(tahunLalu);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: tahunLalu,
        matching: find.textContaining('Jumlah transaksi:'),
      ),
      findsNothing,
    );
  });

  testWidgets('current year history shows months without a year dropdown', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sekarang = DateTime.now();
    final bulan = [
      for (var i = 12; i >= 1; i--)
        if (i != sekarang.month) i,
    ];
    final terbaru = DateTime(sekarang.year, bulan.first);
    final terlama = DateTime(sekarang.year, bulan.last);
    final lama = DateTime(sekarang.year - 1, 1);
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [
          for (final (id, tanggal) in [
            (1, sekarang),
            (2, terbaru),
            (3, terlama),
            (4, lama),
          ])
            {
              'id': id,
              'judul': 'Transaksi $id',
              'nominal': id * 1000,
              'jenis': 'pemasukan',
              'rekening_id': 1,
              'tanggal': _tanggal(tanggal),
            },
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    final tahunBerjalan = find.byKey(
      ValueKey('riwayat-tahun-${sekarang.year}'),
    );
    Finder headerBulan(DateTime tanggal) => find.byKey(
      ValueKey('riwayat-bulan-${DateFormat('yyyy-MM').format(tanggal)}'),
    );
    final bulanTerbaru = headerBulan(terbaru);
    final bulanTerlama = headerBulan(terlama);
    final tahunLama = find.byKey(ValueKey('riwayat-tahun-${lama.year}'));
    final bulanLama = headerBulan(lama);
    expect(tahunBerjalan, findsNothing);
    expect(find.byKey(const ValueKey('transaksi-harian-1')), findsOneWidget);
    expect(bulanTerbaru, findsOneWidget);
    expect(bulanTerlama, findsOneWidget);
    expect(
      tester.getTopLeft(bulanTerbaru).dy,
      lessThan(tester.getTopLeft(bulanTerlama).dy),
    );
    expect(
      tester.getTopLeft(bulanTerlama).dy,
      lessThan(tester.getTopLeft(tahunLama).dy),
    );
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsNothing);
    expect(bulanLama, findsNothing);

    await tester.tap(bulanTerbaru);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsOneWidget);
    expect(
      find.descendant(of: bulanTerbaru, matching: find.text('Masuk: Rp 2.000')),
      findsOneWidget,
    );
    await tester.tap(bulanTerlama);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsNothing);
    expect(find.byKey(const ValueKey('transaksi-harian-3')), findsOneWidget);
    await tester.tap(tahunLama);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('transaksi-harian-3')), findsNothing);
    await tester.tap(bulanLama);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('transaksi-harian-4')), findsOneWidget);
    await tester.tap(bulanTerbaru);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('transaksi-harian-4')), findsNothing);
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsOneWidget);
  });

  testWidgets('date filter applies before grouping daily history', (
    tester,
  ) async {
    final sekarang = DateTime.now();
    final lalu = DateTime(sekarang.year, sekarang.month - 1, 1);
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [
          for (final (id, tanggal) in [(1, sekarang), (2, lalu)])
            {
              'id': id,
              'judul': 'Transaksi $id',
              'nominal': 1000,
              'jenis': 'pemasukan',
              'rekening_id': 1,
              'tanggal': _tanggal(tanggal),
            },
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    final header = lalu.year == sekarang.year
        ? find.byKey(
            ValueKey('riwayat-bulan-${DateFormat('yyyy-MM').format(lalu)}'),
          )
        : find.byKey(ValueKey('riwayat-tahun-${lalu.year}'));
    expect(header, findsOneWidget);
    await tester.tap(find.byKey(const Key('filter-tanggal-transaksi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${sekarang.day}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('${sekarang.day}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('transaksi-harian-1')), findsOneWidget);
    expect(header, findsNothing);
    await tester.tap(find.byKey(const Key('hapus-filter-tanggal-transaksi')));
    await tester.pumpAndSettle();
    expect(header, findsOneWidget);
  });

  testWidgets('history summaries include only dates within the active range', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sekarang = DateTime.now();
    final lalu = DateTime(sekarang.year, sekarang.month - 1);
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [
          for (final (id, hari, nominal) in [(1, 10, 1000), (2, 20, 2000)])
            {
              'id': id,
              'judul': 'Transaksi $id',
              'nominal': nominal,
              'jenis': 'pemasukan',
              'rekening_id': 1,
              'tanggal': _tanggal(DateTime(lalu.year, lalu.month, hari)),
            },
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-tanggal-transaksi')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView).last, const Offset(0, 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('10').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan').last);
    await tester.pumpAndSettle();

    final tahun = find.byKey(ValueKey('riwayat-tahun-${lalu.year}'));
    if (lalu.year != sekarang.year) {
      await tester.tap(tahun);
      await tester.pumpAndSettle();
      for (final teks in [
        'Jumlah transaksi: 1',
        'Masuk: Rp 1.000',
        'Keluar: Rp 0',
      ]) {
        expect(
          find.descendant(of: tahun, matching: find.text(teks)),
          findsOneWidget,
        );
      }
    }
    final bulan = find.byKey(
      ValueKey('riwayat-bulan-${DateFormat('yyyy-MM').format(lalu)}'),
    );
    await tester.tap(bulan);
    await tester.pumpAndSettle();
    for (final teks in [
      'Jumlah transaksi: 1',
      'Masuk: Rp 1.000',
      'Keluar: Rp 0',
    ]) {
      expect(
        find.descendant(of: bulan, matching: find.text(teks)),
        findsOneWidget,
      );
    }
    expect(find.byKey(const ValueKey('transaksi-harian-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsNothing);
  });

  testWidgets(
    'future transactions are grouped and English summaries localized',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'pengaturan_bahasa': 'en'});
      final sekarang = DateTime.now();
      final masaDepan = DateTime(sekarang.year, sekarang.month + 1);
      await tester.pumpWidget(
        AplikasiKeuangan(
          keamanan: _keamananPalsu(),
          muatTransaksi: () async => [
            for (final (id, tanggal) in [(1, sekarang), (2, masaDepan)])
              {
                'id': id,
                'judul': 'Transaksi $id',
                'nominal': 1000,
                'jenis': 'pemasukan',
                'tanggal': _tanggal(tanggal),
              },
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arus Kas'));
      await tester.pumpAndSettle();
      final tahun = find.byKey(ValueKey('riwayat-tahun-${masaDepan.year}'));
      expect(find.byKey(const ValueKey('transaksi-harian-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('transaksi-harian-2')), findsNothing);
      if (masaDepan.year != sekarang.year) {
        await tester.tap(tahun);
        await tester.pumpAndSettle();
      }
      final bulan = find.byKey(
        ValueKey('riwayat-bulan-${DateFormat('yyyy-MM').format(masaDepan)}'),
      );
      expect(
        find.descendant(
          of: bulan,
          matching: find.text(DateFormat('MMMM', 'en').format(masaDepan)),
        ),
        findsOneWidget,
      );
      await tester.tap(bulan);
      await tester.pumpAndSettle();
      for (final teks in [
        'Number of transactions: 1',
        'Income: Rp 1.000',
        'Expense: Rp 0',
      ]) {
        expect(
          find.descendant(of: bulan, matching: find.text(teks)),
          findsOneWidget,
        );
      }
      expect(find.byKey(const ValueKey('transaksi-harian-2')), findsOneWidget);
    },
  );

  testWidgets('history headers fit a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'pengaturan_ukuran_teks': 'large'});
    final lalu = DateTime(DateTime.now().year - 1, 1);
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Riwayat',
            'nominal': 1234567,
            'jenis': 'pemasukan',
            'tanggal': _tanggal(lalu),
          },
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('riwayat-tahun-${lalu.year}')));
    await tester.pumpAndSettle();
    final bulan = find.byKey(
      ValueKey('riwayat-bulan-${DateFormat('yyyy-MM').format(lalu)}'),
    );
    await tester.ensureVisible(bulan);
    await tester.tap(bulan);
    await tester.pumpAndSettle();
  });

  testWidgets('filters daily transactions by selected date range', (
    WidgetTester tester,
  ) async {
    final hariIni = DateTime.now();
    final kemarin = hariIni.subtract(const Duration(days: 1));
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          for (final (id, tanggal, jenis, nominal) in [
            (1, hariIni, 'pemasukan', 12000),
            (2, hariIni, 'pengeluaran', 10000),
            (3, kemarin, 'pemasukan', 5000),
            (4, kemarin, 'pengeluaran', 25000),
          ])
            {
              'id': id,
              'judul': 'Transaksi $id',
              'nominal': nominal,
              'jenis': jenis,
              'rekening_id': 1,
              'kategori': 'Lainnya',
              'tanggal': _tanggal(tanggal),
            },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();

    expect(
      _bacaDataText(
        tester.widget(find.byKey(const Key('sisa-saldo-transaksi-harian'))),
      ),
      'Rp 0',
    );
    expect(find.text('Sisa Saldo Kas'), findsOneWidget);
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(const Key('total-pemasukan-transaksi-harian')),
        ),
      ),
      'Rp 17.000',
    );
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(const Key('total-pengeluaran-transaksi-harian')),
        ),
      ),
      'Rp 35.000',
    );

    await tester.tap(find.byKey(const Key('filter-tanggal-transaksi')));
    await tester.pumpAndSettle();
    final tanggalHariIni = find.text('${hariIni.day}').last;
    await tester.tap(tanggalHariIni);
    await tester.pumpAndSettle();
    await tester.tap(find.text('${hariIni.day}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan').last);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('transaksi-harian-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('transaksi-harian-3')), findsNothing);
    expect(find.byKey(const ValueKey('transaksi-harian-4')), findsNothing);
    expect(find.byKey(const Key('rentang-filter-transaksi')), findsOneWidget);
    expect(find.text('Sisa saldo periode'), findsOneWidget);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const Key('sisa-saldo-transaksi-harian'))),
      ),
      'Rp 2.000',
    );
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(const Key('total-pemasukan-transaksi-harian')),
        ),
      ),
      'Rp 12.000',
    );
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(const Key('total-pengeluaran-transaksi-harian')),
        ),
      ),
      'Rp 10.000',
    );

    await tester.tap(find.byKey(const Key('hapus-filter-tanggal-transaksi')));
    await tester.pumpAndSettle();
    if (kemarin.month != hariIni.month || kemarin.year != hariIni.year) {
      await _bukaRiwayatJikaPerlu(tester, kemarin);
    }
    expect(find.byKey(const ValueKey('transaksi-harian-3')), findsOneWidget);
    expect(find.text('Sisa Saldo Kas'), findsOneWidget);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const Key('sisa-saldo-transaksi-harian'))),
      ),
      'Rp 0',
    );
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(const Key('total-pemasukan-transaksi-harian')),
        ),
      ),
      'Rp 17.000',
    );
  });

  for (final (adaPengeluaran, saldoDiharapkan) in [
    (true, '-Rp 10.000'),
    (false, 'Rp 0'),
  ]) {
    testWidgets('filtered daily balance: $saldoDiharapkan', (tester) async {
      final hariIni = DateTime.now();
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => [
            {
              'id': 1,
              'judul': 'Sebelumnya',
              'nominal': 50000,
              'jenis': 'pemasukan',
              'rekening_id': 1,
              'tanggal': _tanggal(hariIni.subtract(const Duration(days: 1))),
            },
            if (adaPengeluaran)
              {
                'id': 2,
                'judul': 'Pengeluaran',
                'nominal': 10000,
                'jenis': 'pengeluaran',
                'rekening_id': 1,
                'tanggal': _tanggal(hariIni),
              },
          ],
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arus Kas'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('filter-tanggal-transaksi')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${hariIni.day}').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('${hariIni.day}').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan').last);
      await tester.pumpAndSettle();
      expect(
        _bacaDataText(
          tester.widget(find.byKey(const Key('sisa-saldo-transaksi-harian'))),
        ),
        saldoDiharapkan,
      );
      if (!adaPengeluaran) {
        expect(
          find.text('Tidak ada transaksi pada rentang tanggal yang dipilih.'),
          findsOneWidget,
        );
      }
    });
  }

  for (final (pengeluaran, hasil, bahasa) in [
    (200, '-Rp 100', 'id'),
    (100, 'Rp 0', 'en'),
  ]) {
    testWidgets('realtime chart shows $hasil in $bahasa', (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'pengaturan_bahasa': bahasa,
        'pengaturan_ukuran_teks': 'large',
      });
      final sekarang = DateTime.now();
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => [
            for (final (id, jenis, nominal, tanggal) in [
              (1, 'pemasukan', 100, sekarang),
              (2, 'pengeluaran', pengeluaran, sekarang),
              (
                3,
                'pemasukan',
                5000,
                DateTime(sekarang.year, sekarang.month - 1),
              ),
            ])
              {
                'id': id,
                'judul': 'Transaksi $id',
                'nominal': nominal,
                'jenis': jenis,
                'tanggal': _tanggal(tanggal),
              },
          ],
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      final grafik = find.byKey(const Key('grafik-total-bulan'));
      expect(find.text('Realtime'), findsOneWidget);
      expect(
        find.descendant(
          of: grafik,
          matching: find.text(bahasa == 'en' ? 'Difference' : 'Selisih'),
        ),
        findsOneWidget,
      );
      expect(
        _bacaDataText(
          tester.widget(find.byKey(const Key('selisih-grafik-bulan'))),
        ),
        hasil,
      );
      final batasGrafik = tester
          .getTopRight(
            find
                .descendant(
                  of: grafik,
                  matching: find.byType(LinearProgressIndicator),
                )
                .first,
          )
          .dx;
      for (final kunci in [
        'nominal-grafik-Pemasukan',
        'nominal-grafik-Pengeluaran',
        'selisih-grafik-bulan',
      ]) {
        expect(
          tester.getTopRight(find.byKey(Key(kunci))).dx,
          closeTo(batasGrafik, 0.1),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows monthly, yearly, and custom dashboard periods', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final hariIni = DateTime.now();
    final transaksi = [
      {
        'id': 1,
        'judul': 'Gaji',
        'nominal': 100000,
        'jenis': 'pemasukan',
        'tanggal': _tanggal(hariIni),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 2,
        'judul': 'Belanja',
        'nominal': 25000,
        'jenis': 'pengeluaran',
        'tanggal': _tanggal(hariIni),
        'lunas': 0,
        'total_terbayar': 0,
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transaksi,
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Realtime'), findsOneWidget);
    final grafikBulan = find.byKey(const Key('grafik-total-bulan'));
    expect(
      find.descendant(of: grafikBulan, matching: find.text('Selisih')),
      findsOneWidget,
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const Key('selisih-grafik-bulan'))),
      ),
      'Rp 75.000',
    );
    final batasGrafik = tester
        .getTopRight(
          find
              .descendant(
                of: grafikBulan,
                matching: find.byType(LinearProgressIndicator),
              )
              .first,
        )
        .dx;
    for (final kunci in [
      'nominal-grafik-Pemasukan',
      'nominal-grafik-Pengeluaran',
      'selisih-grafik-bulan',
    ]) {
      expect(
        tester.getTopRight(find.byKey(Key(kunci))).dx,
        closeTo(batasGrafik, 0.1),
      );
    }
    expect(find.byKey(const Key('grafik-lingkar-arus-kas')), findsOneWidget);
    expect(find.text('Sisa saldo'), findsNWidgets(2));
    expect(find.text('75.000'), findsOneWidget);
    expect(find.text('25.000'), findsOneWidget);

    await tester.tap(find.text('Tahunan'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('selisih-grafik-bulan')), findsNothing);
    void periksaPosisiSaldo() {
      final area = find.byKey(const Key('area-saldo-bersih-periode'));
      final ikon = find.byKey(const Key('ikon-saldo-bersih-periode'));
      final label = find.text('Saldo Bersih Periode');
      final nominal = find.byKey(const Key('saldo-bersih-periode'));
      for (final item in [ikon, label, nominal]) {
        expect(
          tester.getCenter(item).dx,
          closeTo(tester.getCenter(area).dx, 0.1),
        );
      }
      expect(
        tester.getBottomLeft(ikon).dy,
        lessThan(tester.getTopLeft(label).dy),
      );
      expect(
        tester.getBottomLeft(label).dy,
        lessThan(tester.getTopLeft(nominal).dy),
      );
    }

    periksaPosisiSaldo();
    expect(
      tester.getTopRight(find.byKey(const Key('nominal-grafik-Pemasukan'))).dx,
      closeTo(
        tester
            .getTopRight(find.byKey(const Key('nominal-grafik-Pengeluaran')))
            .dx,
        0.1,
      ),
    );
    expect(find.text('Periode laporan'), findsNothing);
    await tester.tap(find.byKey(const Key('pilih-periode-laporan')));
    await tester.pumpAndSettle();
    expect(find.text('PILIH TAHUN LAPORAN'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Total transaksi pada periode'), findsNothing);
    expect(find.byKey(const Key('jumlah-transaksi-periode')), findsNothing);
    expect(find.text('Semua Transaksi (2)'), findsNothing);
    expect(find.text('Pengeluaran Terbesar'), findsNothing);
    expect(find.text('Ringkasan per bulan'), findsOneWidget);
    expect(
      find.byKey(ValueKey('ringkasan-bulan-${hariIni.year}-${hariIni.month}')),
      findsOneWidget,
    );

    final ringkasanBulan = find.byKey(
      ValueKey('ringkasan-bulan-${hariIni.year}-${hariIni.month}'),
    );
    await tester.ensureVisible(ringkasanBulan);
    final jumlahTransaksiBulan = find.byKey(
      ValueKey('jumlah-transaksi-bulan-${hariIni.year}-${hariIni.month}'),
    );
    final masukBulan = find.byKey(
      ValueKey('masuk-bulan-${hariIni.year}-${hariIni.month}'),
    );
    final keluarBulan = find.byKey(
      ValueKey('keluar-bulan-${hariIni.year}-${hariIni.month}'),
    );
    expect(
      _bacaDataText(tester.widget(jumlahTransaksiBulan)),
      'Jumlah transaksi: 2',
    );
    expect(_bacaDataText(tester.widget(masukBulan)), 'Rp 100.000');
    expect(_bacaDataText(tester.widget(keluarBulan)), 'Rp 25.000');
    expect(
      find.descendant(of: ringkasanBulan, matching: find.text('Masuk:')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: ringkasanBulan, matching: find.text('Keluar:')),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(jumlahTransaksiBulan).dy,
      lessThan(tester.getTopLeft(masukBulan).dy),
    );
    expect(
      tester.getTopLeft(masukBulan).dy,
      lessThan(tester.getTopLeft(keluarBulan).dy),
    );
    final pemisahSaldoBersih = find.byKey(
      ValueKey('pemisah-keluar-saldo-bersih-${hariIni.year}-${hariIni.month}'),
    );
    final saldoBersihBulan = find.byKey(
      ValueKey('saldo-bersih-bulan-${hariIni.year}-${hariIni.month}'),
    );
    final nilaiSaldoBersihBulan = find.byKey(
      ValueKey('nilai-saldo-bersih-bulan-${hariIni.year}-${hariIni.month}'),
    );
    final namaBulan = tester.widget<lokal.Text>(
      find.byKey(
        ValueKey('nama-bulan-ringkasan-${hariIni.year}-${hariIni.month}'),
      ),
    );
    expect(namaBulan.style?.fontWeight, FontWeight.bold);
    expect(_bacaDataText(tester.widget(saldoBersihBulan)), 'Saldo bersih');
    expect(_bacaDataText(tester.widget(nilaiSaldoBersihBulan)), 'Rp 75.000');
    expect(
      tester.getTopRight(masukBulan).dx,
      closeTo(tester.getTopRight(nilaiSaldoBersihBulan).dx, 0.1),
    );
    expect(
      tester.getTopRight(keluarBulan).dx,
      closeTo(tester.getTopRight(nilaiSaldoBersihBulan).dx, 0.1),
    );
    expect(pemisahSaldoBersih, findsOneWidget);
    expect(
      tester.getTopLeft(keluarBulan).dy,
      lessThan(tester.getTopLeft(pemisahSaldoBersih).dy),
    );
    expect(
      tester.getTopLeft(pemisahSaldoBersih).dy,
      lessThan(tester.getTopLeft(saldoBersihBulan).dy),
    );
    expect(
      tester.getTopLeft(saldoBersihBulan).dx,
      lessThan(tester.getTopLeft(nilaiSaldoBersihBulan).dx),
    );
    await tester.tap(ringkasanBulan);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('label-periode-bulan')), findsOneWidget);
    expect(find.byKey(const Key('selisih-grafik-bulan')), findsNothing);
    expect(find.byKey(const Key('pilih-periode-laporan')), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    periksaPosisiSaldo();
    expect(find.text('Periode laporan'), findsNothing);
    expect(find.text('Total transaksi pada periode'), findsNothing);
    expect(find.byKey(const Key('jumlah-transaksi-periode')), findsNothing);
    expect(find.text('Semua Transaksi (2)'), findsNothing);
    expect(
      find.byKey(const ValueKey('daftar-transaksi-pemasukan-periode')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('daftar-transaksi-pengeluaran-periode')),
      findsOneWidget,
    );
    expect(find.text('Total transaksi pada periode'), findsNothing);
    expect(find.byKey(const Key('jumlah-transaksi-periode')), findsNothing);
    expect(find.text('Pengeluaran Terbesar'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pilih-periode-laporan')));
    await tester.pumpAndSettle();
    expect(find.text('PILIH RENTANG TANGGAL'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets('yearly monthly amounts align on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'pengaturan_ukuran_teks': 'large'});
    final tahun = DateTime.now().year;
    final tanggal = _tanggal(DateTime(tahun, 1, 1));
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Gaji',
            'nominal': 3,
            'jenis': 'pemasukan',
            'tanggal': tanggal,
          },
          {
            'id': 2,
            'judul': 'Belanja',
            'nominal': 123456,
            'jenis': 'pengeluaran',
            'tanggal': tanggal,
          },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tahunan'));
    await tester.pumpAndSettle();
    final januari = find.byKey(ValueKey('ringkasan-bulan-$tahun-1'));
    await tester.ensureVisible(januari);
    await tester.pumpAndSettle();

    final masuk = find.byKey(ValueKey('masuk-bulan-$tahun-1'));
    final keluar = find.byKey(ValueKey('keluar-bulan-$tahun-1'));
    final saldo = find.byKey(ValueKey('nilai-saldo-bersih-bulan-$tahun-1'));
    expect(_bacaDataText(tester.widget(saldo)), '-Rp 123.453');
    expect(
      tester.getTopRight(masuk).dx,
      closeTo(tester.getTopRight(saldo).dx, 0.1),
    );
    expect(
      tester.getTopRight(keluar).dx,
      closeTo(tester.getTopRight(saldo).dx, 0.1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('opens the selected month from the yearly summary', (
    WidgetTester tester,
  ) async {
    final hariIni = DateTime.now();
    final bulanLalu = DateTime(
      hariIni.year,
      hariIni.month == 1 ? 1 : hariIni.month - 1,
    );
    final transaksi = [
      {
        'id': 1,
        'judul': 'Gaji Bulan Lalu',
        'nominal': 80000,
        'jenis': 'pemasukan',
        'tanggal': _tanggal(DateTime(bulanLalu.year, bulanLalu.month, 12)),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 2,
        'judul': 'Belanja Bulan Lalu',
        'kategori': 'Belanja Bulan Lalu',
        'nominal': 20000,
        'jenis': 'pengeluaran',
        'tanggal': _tanggal(DateTime(bulanLalu.year, bulanLalu.month, 18)),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 3,
        'judul': 'Pengeluaran Bulan Ini',
        'kategori': 'Pengeluaran Bulan Ini',
        'nominal': 99000,
        'jenis': 'pengeluaran',
        'tanggal': _tanggal(DateTime(hariIni.year, hariIni.month, 2)),
        'lunas': 0,
        'total_terbayar': 0,
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transaksi,
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    final posisiIkonDashboard = tester
        .getTopLeft(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byIcon(Icons.bar_chart),
          ),
        )
        .dx;
    final posisiJudulDashboard = tester
        .getTopLeft(find.text('Dashboard Laporan'))
        .dx;
    await tester.tap(find.text('Tahunan'));
    await tester.pumpAndSettle();
    final ringkasanBulanLalu = find.byKey(
      ValueKey('ringkasan-bulan-${bulanLalu.year}-${bulanLalu.month}'),
    );
    await tester.ensureVisible(ringkasanBulanLalu);
    await tester.tap(ringkasanBulanLalu);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('halaman-detail-rekap')), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(
      tester.getTopLeft(find.byIcon(Icons.analytics_outlined)).dx,
      closeTo(posisiIkonDashboard, 0.1),
    );
    expect(
      tester.getTopLeft(find.text('Detail Rekap')).dx,
      closeTo(posisiJudulDashboard, 0.1),
    );
    final awalBulanLalu = DateTime(bulanLalu.year, bulanLalu.month);
    final akhirBulanLalu = DateTime(bulanLalu.year, bulanLalu.month + 1, 0);
    expect(
      find.text(
        '${DateFormat('dd MMM yyyy', 'id').format(awalBulanLalu)} - '
        '${DateFormat('dd MMM yyyy', 'id').format(akhirBulanLalu)}',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('ringkasan-arus-kas-Belanja Bulan Lalu')),
      findsOneWidget,
    );
    if (bulanLalu.month != hariIni.month) {
      expect(
        find.byKey(const ValueKey('ringkasan-arus-kas-Pengeluaran Bulan Ini')),
        findsNothing,
      );
    }
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('nominal-grafik-Pemasukan'))),
      ),
      'Rp 80.000',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('nominal-grafik-Pengeluaran'))),
      ),
      bulanLalu.month == hariIni.month ? 'Rp 119.000' : 'Rp 20.000',
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('halaman-detail-rekap')), findsNothing);
    expect(find.text('Ringkasan per bulan'), findsOneWidget);
  });

  testWidgets('monthly detail groups income and expenses in three tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tahun = DateTime.now().year;
    final tanggal = _tanggal(DateTime(tahun, 1, 10));
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Gaji',
            'kategori': 'Kerja',
            'nominal': 160,
            'jenis': 'pemasukan',
            'tanggal': tanggal,
          },
          {
            'id': 2,
            'judul': 'gaji',
            'kategori': 'kerja',
            'nominal': 150,
            'jenis': 'pemasukan',
            'tanggal': '${tanggal}T13:00:00',
          },
          {
            'id': 3,
            'judul': '',
            'nominal': 31,
            'jenis': 'pemasukan',
            'tanggal': _tanggalLama(DateTime(tahun, 1, 11)),
          },
          {
            'id': 4,
            'judul': 'Belanja',
            'kategori': 'Makan',
            'nominal': 40,
            'jenis': 'pengeluaran',
            'tanggal': tanggal,
          },
          {
            'id': 5,
            'judul': '',
            'nominal': 22,
            'jenis': 'pengeluaran',
            'tanggal': _tanggal(DateTime(tahun, 1, 12)),
          },
          {
            'id': 6,
            'judul': 'Bulan lain',
            'kategori': 'Lain',
            'nominal': 999,
            'jenis': 'pemasukan',
            'tanggal': _tanggal(DateTime(tahun, 2, 1)),
          },
          {
            'id': 7,
            'judul': 'Hutang',
            'nominal': 999,
            'jenis': 'hutang',
            'tanggal': tanggal,
          },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tahunan'));
    await tester.pumpAndSettle();
    final januari = find.byKey(ValueKey('ringkasan-bulan-$tahun-1'));
    await tester.ensureVisible(januari);
    await tester.tap(januari);
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('halaman-detail-rekap')),
        matching: find.text('Detail Rekap'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('halaman-detail-rekap')),
        matching: find.byIcon(Icons.analytics_outlined),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('grafik-lingkar-arus-kas')), findsOneWidget);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('nominal-grafik-Pemasukan'))),
      ),
      'Rp 341',
    );

    await tester.tap(find.byKey(const Key('tab-rekap-kategori')));
    await tester.pumpAndSettle();
    expect(find.text('Pemasukan per Kategori'), findsOneWidget);
    expect(find.text('Pengeluaran per Kategori'), findsOneWidget);
    final panelPemasukan = find.byKey(
      const Key('rekap-panel-kategori-pemasukan'),
    );
    final panelPengeluaran = find.byKey(
      const Key('rekap-panel-kategori-pengeluaran'),
    );
    expect(
      tester.getTopLeft(panelPengeluaran).dy -
          tester.getBottomLeft(panelPemasukan).dy,
      lessThanOrEqualTo(2),
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const Key('rekap-total-kategori-pemasukan'))),
      ),
      'Rp 341',
    );
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(const Key('rekap-rata-rata-kategori-pemasukan')),
        ),
      ),
      'Rp 171',
    );
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(const Key('rekap-rata-rata-kategori-pengeluaran')),
        ),
      ),
      'Rp 31',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const Key('rekap-total-kategori-selisih'))),
      ),
      'Rp 279',
    );
    final kerja = find.byKey(const Key('rekap-kategori-pemasukan-Kerja'));
    expect(tester.getSize(kerja).height, lessThan(30));
    expect(
      find.descendant(of: kerja, matching: find.text('Rp 310')),
      findsOneWidget,
    );
    final barKerja = find.byKey(
      const Key('grafik-bar-kategori-pemasukan-Kerja'),
    );
    expect(tester.widget<LinearProgressIndicator>(barKerja).value, 1);
    expect(
      tester.getTopLeft(barKerja).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(kerja).dy),
    );
    final kategoriKosong = find.byKey(
      const Key('rekap-kategori-pemasukan-Tanpa kategori'),
    );
    final tepiKanan = tester
        .getTopRight(find.byKey(const Key('rekap-total-kategori-pemasukan')))
        .dx;
    for (final nominal in [
      find.byKey(const Key('rekap-rata-rata-kategori-pemasukan')),
      find.byKey(const Key('rekap-total-kategori-pengeluaran')),
      find.byKey(const Key('rekap-rata-rata-kategori-pengeluaran')),
      find.byKey(const Key('rekap-total-kategori-selisih')),
      find.descendant(of: kerja, matching: find.text('Rp 310')),
      find.descendant(of: kategoriKosong, matching: find.text('Rp 31')),
    ]) {
      expect(
        tester.getTopRight(nominal).dx,
        closeTo(tepiKanan, 0.1),
        reason: '$nominal',
      );
    }
    expect(
      tester.getTopLeft(kategoriKosong).dy - tester.getBottomLeft(barKerja).dy,
      lessThanOrEqualTo(3),
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(
              const Key('grafik-bar-kategori-pemasukan-Tanpa kategori'),
            ),
          )
          .value,
      closeTo(0.1, 0.0001),
    );
    expect(
      find.byKey(const Key('rekap-kategori-pemasukan-Tanpa kategori')),
      findsOneWidget,
    );
    final makan = find.byKey(const Key('rekap-kategori-pengeluaran-Makan'));
    await tester.ensureVisible(makan);
    expect(
      find.descendant(of: makan, matching: find.text('Rp 40')),
      findsOneWidget,
    );
    expect(
      tester
          .getTopRight(find.descendant(of: makan, matching: find.text('Rp 40')))
          .dx,
      closeTo(tepiKanan, 0.1),
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const Key('grafik-bar-kategori-pengeluaran-Makan')),
          )
          .value,
      1,
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(
              const Key('grafik-bar-kategori-pengeluaran-Tanpa kategori'),
            ),
          )
          .value,
      closeTo(0.55, 0.0001),
    );
    expect(
      find.byKey(const Key('rekap-kategori-pengeluaran-Tanpa kategori')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('rekap-kategori-pemasukan-Lain')),
      findsNothing,
    );

    final tabJudul = find.byKey(const Key('tab-rekap-judul'));
    await tester.ensureVisible(tabJudul);
    await tester.tap(tabJudul);
    await tester.pumpAndSettle();
    expect(find.text('Pemasukan per Keterangan'), findsOneWidget);
    expect(find.text('Pengeluaran per Keterangan'), findsOneWidget);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const Key('rekap-total-judul-selisih'))),
      ),
      'Rp 279',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const Key('rekap-rata-rata-judul-pemasukan'))),
      ),
      'Rp 171',
    );
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(const Key('rekap-rata-rata-judul-pengeluaran')),
        ),
      ),
      'Rp 31',
    );
    final gaji = find.byKey(const Key('rekap-judul-pemasukan-Gaji'));
    expect(
      find.descendant(of: gaji, matching: find.text('Rp 310')),
      findsOneWidget,
    );
    expect(
      tester
          .getTopRight(find.descendant(of: gaji, matching: find.text('Rp 310')))
          .dx,
      closeTo(
        tester
            .getTopRight(find.byKey(const Key('rekap-total-judul-selisih')))
            .dx,
        0.1,
      ),
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const Key('grafik-bar-judul-pemasukan-Gaji')),
          )
          .value,
      1,
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(
              const Key('grafik-bar-judul-pemasukan-Tanpa keterangan'),
            ),
          )
          .value,
      closeTo(0.1, 0.0001),
    );
    expect(
      find.byKey(const Key('rekap-judul-pemasukan-Tanpa keterangan')),
      findsOneWidget,
    );
    final belanja = find.byKey(const Key('rekap-judul-pengeluaran-Belanja'));
    await tester.ensureVisible(belanja);
    expect(
      find.descendant(of: belanja, matching: find.text('Rp 40')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(
              const Key('grafik-bar-judul-pengeluaran-Tanpa keterangan'),
            ),
          )
          .value,
      closeTo(0.55, 0.0001),
    );
    expect(
      find.byKey(const Key('rekap-judul-pengeluaran-Tanpa keterangan')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('monthly detail bars handle groups with zero totals', (
    tester,
  ) async {
    final sekarang = DateTime.now();
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Nol',
            'kategori': 'Lain',
            'nominal': 0,
            'jenis': 'pemasukan',
            'tanggal': _tanggal(DateTime(sekarang.year, 1, 1)),
          },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tahunan'));
    await tester.pumpAndSettle();
    final januari = find.byKey(ValueKey('ringkasan-bulan-${sekarang.year}-1'));
    await tester.ensureVisible(januari);
    await tester.tap(januari);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tab-rekap-kategori')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const Key('grafik-bar-kategori-pemasukan-Lain')),
          )
          .value,
      0,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('monthly detail handles empty income and one expense day', (
    tester,
  ) async {
    final sekarang = DateTime.now();
    final bulan = sekarang.month >= 2 ? 2 : 1;
    final jumlahHari = DateTime(sekarang.year, bulan + 1, 0).day;
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Belanja',
            'kategori': 'Makan',
            'nominal': jumlahHari * 10,
            'jenis': 'pengeluaran',
            'tanggal': _tanggal(DateTime(sekarang.year, bulan, 1)),
          },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tahunan'));
    await tester.pumpAndSettle();
    final ringkasan = find.byKey(
      ValueKey('ringkasan-bulan-${sekarang.year}-$bulan'),
    );
    await tester.ensureVisible(ringkasan);
    await tester.tap(ringkasan);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tab-rekap-kategori')));
    await tester.pumpAndSettle();
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(const Key('rekap-rata-rata-kategori-pemasukan')),
        ),
      ),
      'Rp 0',
    );
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(const Key('rekap-rata-rata-kategori-pengeluaran')),
        ),
      ),
      'Rp ${jumlahHari * 10}',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const Key('rekap-total-kategori-selisih'))),
      ),
      '-Rp ${jumlahHari * 10}',
    );
    expect(find.text('Belum ada data.'), findsOneWidget);
  });

  for (final tema in ['light', 'dark']) {
    testWidgets('monthly detail remains legible in $tema theme', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'pengaturan_tema': tema,
        'pengaturan_ukuran_teks': 'large',
      });
      final tahun = DateTime.now().year;
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => [
            {
              'id': 1,
              'judul': 'Judul pemasukan dengan keterangan yang cukup panjang',
              'kategori': 'Kategori pemasukan dengan nama yang cukup panjang',
              'nominal': 3,
              'jenis': 'pemasukan',
              'tanggal': _tanggal(DateTime(tahun, 1, 1)),
            },
            {
              'id': 2,
              'judul': 'Belanja',
              'kategori': 'Makan',
              'nominal': 1,
              'jenis': 'pengeluaran',
              'tanggal': _tanggal(DateTime(tahun, 1, 2)),
            },
          ],
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tahunan'));
      await tester.pumpAndSettle();
      final januari = find.byKey(ValueKey('ringkasan-bulan-$tahun-1'));
      await tester.ensureVisible(januari);
      await tester.tap(januari);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tab-rekap-kategori')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const Key(
            'rekap-kategori-pemasukan-Kategori pemasukan dengan nama yang cukup panjang',
          ),
        ),
        findsOneWidget,
      );
      for (final jenis in ['pemasukan', 'pengeluaran', 'selisih']) {
        final panel = tester.widget<Container>(
          find.byKey(ValueKey('rekap-panel-kategori-$jenis')),
        );
        final latar = (panel.decoration! as BoxDecoration).color!;
        final teks = tester.widget(
          find.byKey(ValueKey('rekap-total-kategori-$jenis')),
        );
        expect(
          _kontrasWarna(_bacaGayaText(teks)!.color!, latar),
          greaterThanOrEqualTo(4.5),
        );
        final warnaTeks = Theme.of(
          tester.element(find.byKey(ValueKey('rekap-panel-kategori-$jenis'))),
        ).colorScheme.onSurface;
        expect(_kontrasWarna(warnaTeks, latar), greaterThanOrEqualTo(4.5));
      }
      final tabJudul = find.byKey(const Key('tab-rekap-judul'));
      await tester.ensureVisible(tabJudul);
      await tester.tap(tabJudul);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('rekap-total-judul-selisih')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('monthly chart fits many labels on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tanggal = _tanggal(DateTime.now());
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          for (var i = 0; i < 12; i++)
            {
              'id': i,
              'judul': 'Pengeluaran $i',
              'kategori': 'Pengeluaran $i',
              'nominal': (i + 1) * 100,
              'jenis': 'pengeluaran',
              'tanggal': tanggal,
            },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    final grafik = find.byKey(const Key('grafik-lingkar-arus-kas'));
    final tengah = tester.getCenter(grafik).dx;
    final posisi = <Rect>[];
    for (var i = 0; i < 12; i++) {
      final label = find.byKey(ValueKey('grafik-keterangan-Pengeluaran $i'));
      final titik = find.byKey(ValueKey('titik-grafik-Pengeluaran $i'));
      expect(label, findsOneWidget);
      expect(titik, findsOneWidget);
      if (tester.getCenter(label).dx < tengah) {
        expect(
          tester.getTopRight(label).dx,
          lessThan(tester.getTopLeft(titik).dx),
        );
      } else {
        expect(
          tester.getTopRight(titik).dx,
          lessThan(tester.getTopLeft(label).dx),
        );
      }
      posisi.add(tester.getRect(label));
    }
    for (var i = 0; i < posisi.length; i++) {
      for (var j = i + 1; j < posisi.length; j++) {
        if ((posisi[i].center.dx < tengah) == (posisi[j].center.dx < tengah)) {
          expect(posisi[i].overlaps(posisi[j]), isFalse);
        }
      }
    }
    final grafikTotal = find.byKey(const Key('grafik-total-bulan'));
    final batang = tester.widgetList<LinearProgressIndicator>(
      find.descendant(
        of: grafikTotal,
        matching: find.byType(LinearProgressIndicator),
      ),
    );
    expect(batang.map((item) => item.value), [0, 1]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps period tabs visible while scrolling in every mode', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    final tabs = find.byKey(const Key('pemilih-mode-periode'));
    final posisiAwal = tester.getRect(tabs);

    final isi = find.byKey(const Key('isi-dashboard-scroll'));
    for (final mode in ['Realtime', 'Tahunan', 'Custom']) {
      await tester.tap(find.text(mode));
      await tester.pumpAndSettle();
      expect(tester.getRect(tabs), posisiAwal);

      final scrollable = tester.state<ScrollableState>(
        find.descendant(of: isi, matching: find.byType(Scrollable)).first,
      );
      final sebelum = scrollable.position.pixels;
      expect(sebelum, 0);
      await tester.drag(isi, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, greaterThan(sebelum));
      expect(tester.getRect(tabs), posisiAwal);
    }
  });

  testWidgets('dashboard excludes linked cash while daily cash keeps it', (
    tester,
  ) async {
    final tanggal = _tanggal(DateTime.now());
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Gaji rutin',
            'nominal': 100,
            'jenis': 'pemasukan',
            'tanggal': tanggal,
            'rekening_id': 1,
            'is_arus_kas_hutang': 0,
          },
          {
            'id': 2,
            'judul': 'Kas tagihan',
            'nominal': 70,
            'jenis': 'pemasukan',
            'tanggal': tanggal,
            'rekening_id': 1,
            'is_arus_kas_hutang': 1,
            'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
          },
        ],
      ),
    );
    await tester.pumpAndSettle();
    for (final mode in ['Realtime', 'Tahunan', 'Custom']) {
      await tester.tap(find.text(mode));
      await tester.pumpAndSettle();
      expect(
        _bacaDataText(
          tester.widget(find.byKey(const ValueKey('nominal-grafik-Pemasukan'))),
        ),
        'Rp 100',
      );
      expect(
        find.text(
          'Arus kas hutang/piutang tidak termasuk dalam analisis rutin.',
        ),
        findsNothing,
      );
    }
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('transaksi-harian-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('edit-transaksi-2')), findsNothing);
    expect(find.byKey(const ValueKey('hapus-transaksi-2')), findsNothing);
    expect(
      find.text(
        'Ubah atau hapus arus kas ini melalui tagihan atau pembayarannya.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('animates dashboard charts after data loads and on reopening', (
    tester,
  ) async {
    final data = Completer<List<Map<String, dynamic>>>();
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () => data.future,
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    data.complete([
      {
        'id': 1,
        'judul': 'Gaji',
        'kategori': 'Kerja',
        'nominal': 100,
        'jenis': 'pemasukan',
        'tanggal': _tanggal(DateTime.now()),
      },
      {
        'id': 2,
        'judul': 'Makan',
        'kategori': 'Makanan',
        'nominal': 40,
        'jenis': 'pengeluaran',
        'tanggal': _tanggal(DateTime.now()),
      },
    ]);
    await tester.pump();
    await tester.pump();
    final lingkar = find.byKey(const Key('grafik-lingkar-arus-kas'));
    double progres() =>
        (tester.widget<CustomPaint>(lingkar).painter as dynamic).progres
            as double;
    final bars = find.descendant(
      of: find.byKey(const Key('grafik-total-bulan')),
      matching: find.byType(LinearProgressIndicator),
    );
    expect(progres(), 0);
    expect(tester.widgetList<LinearProgressIndicator>(bars).first.value, 0);
    await tester.pump(const Duration(milliseconds: 300));
    expect(progres(), inExclusiveRange(0, 1));
    expect(
      tester.widgetList<LinearProgressIndicator>(bars).first.value,
      inExclusiveRange(0, 1),
    );
    await tester.pumpAndSettle();
    expect(progres(), 1);
    expect(tester.widgetList<LinearProgressIndicator>(bars).first.value, 1);

    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dashboard'));
    await tester.pump();
    expect(progres(), 0);
    await tester.pumpAndSettle();
    expect(progres(), 1);

    await tester.tap(find.text('Custom'));
    await tester.pump();
    final customBars = find.byType(LinearProgressIndicator);
    expect(
      tester.widgetList<LinearProgressIndicator>(customBars).first.value,
      0,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester.widgetList<LinearProgressIndicator>(customBars).first.value,
      inExclusiveRange(0, 1),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widgetList<LinearProgressIndicator>(customBars).first.value,
      1,
    );
  });

  testWidgets('animates recap bars again when their tab is reopened', (
    tester,
  ) async {
    final now = DateTime.now();
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Gaji',
            'kategori': 'Kerja',
            'nominal': 100,
            'jenis': 'pemasukan',
            'tanggal': _tanggal(now),
          },
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tahunan'));
    await tester.pumpAndSettle();
    final bulan = find.byKey(
      ValueKey('ringkasan-bulan-${now.year}-${now.month}'),
    );
    await tester.ensureVisible(bulan);
    await tester.tap(bulan);
    await tester.pumpAndSettle();

    Future<void> periksaAnimasiTab(Key tab, Key bar) async {
      await tester.tap(find.byKey(tab));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final nilaiAwal = tester
          .widget<LinearProgressIndicator>(find.byKey(bar))
          .value!;
      expect(nilaiAwal, lessThan(1));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester.widget<LinearProgressIndicator>(find.byKey(bar)).value!,
        greaterThan(nilaiAwal),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<LinearProgressIndicator>(find.byKey(bar)).value, 1);
    }

    await periksaAnimasiTab(
      const Key('tab-rekap-kategori'),
      const Key('grafik-bar-kategori-pemasukan-Kerja'),
    );
    await periksaAnimasiTab(
      const Key('tab-rekap-judul'),
      const Key('grafik-bar-judul-pemasukan-Gaji'),
    );
    await periksaAnimasiTab(
      const Key('tab-rekap-kategori'),
      const Key('grafik-bar-kategori-pemasukan-Kerja'),
    );
    await tester.tap(find.byKey(const Key('tab-rekap-grafik')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final lingkar = tester.widget<CustomPaint>(
      find.byKey(const Key('grafik-lingkar-arus-kas')),
    );
    expect((lingkar.painter as dynamic).progres, lessThan(1));
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion displays charts at their final values', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: AplikasiKeuangan(
          keamanan: _keamananPalsu(),
          muatTransaksi: () async => [
            {
              'id': 1,
              'judul': 'Gaji',
              'kategori': 'Kerja',
              'nominal': 100,
              'jenis': 'pemasukan',
              'tanggal': _tanggal(DateTime.now()),
            },
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dashboard'));
    await tester.pump();
    final painter =
        tester
                .widget<CustomPaint>(
                  find.byKey(const Key('grafik-lingkar-arus-kas')),
                )
                .painter
            as dynamic;
    expect(painter.progres, 1);
    final bar = find.descendant(
      of: find.byKey(const Key('grafik-total-bulan')),
      matching: find.byType(LinearProgressIndicator),
    );
    expect(tester.widgetList<LinearProgressIndicator>(bar).first.value, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('ranks monthly cash transactions by percentage', (
    WidgetTester tester,
  ) async {
    final tanggal = _tanggal(DateTime.now());
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Bonus kecil',
            'nominal': 100,
            'jenis': 'pemasukan',
            'tanggal': tanggal,
          },
          {
            'id': 2,
            'judul': 'Bonus besar',
            'nominal': 300,
            'jenis': 'pemasukan',
            'tanggal': tanggal,
          },
          {
            'id': 3,
            'judul': 'Belanja kecil',
            'kategori': 'Belanja kecil',
            'nominal': 50,
            'jenis': 'pengeluaran',
            'tanggal': tanggal,
          },
          {
            'id': 4,
            'judul': 'Belanja besar',
            'kategori': 'Belanja besar',
            'nominal': 150,
            'jenis': 'pengeluaran',
            'tanggal': tanggal,
          },
          {
            'id': 5,
            'judul': 'Hutang tidak ditampilkan',
            'nominal': 900,
            'jenis': 'hutang',
            'tanggal': tanggal,
          },
          {
            'id': 6,
            'judul': 'Piutang tidak ditampilkan',
            'nominal': 800,
            'jenis': 'piutang',
            'tanggal': tanggal,
          },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('grafik-lingkar-arus-kas')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('grafik-keterangan-Sisa saldo')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('grafik-keterangan-Bonus besar')),
      findsNothing,
    );
    expect(
      tester
          .getCenter(find.byKey(const ValueKey('grafik-keterangan-Sisa saldo')))
          .dx,
      greaterThan(
        tester.getCenter(find.byKey(const Key('grafik-lingkar-arus-kas'))).dx,
      ),
    );
    expect(
      tester
          .getCenter(
            find.byKey(const ValueKey('grafik-keterangan-Belanja besar')),
          )
          .dx,
      lessThan(
        tester.getCenter(find.byKey(const Key('grafik-lingkar-arus-kas'))).dx,
      ),
    );
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('37,5%'), findsOneWidget);
    expect(find.text('12,5%'), findsOneWidget);
    final dynamic painter = tester
        .widget<CustomPaint>(find.byKey(const Key('grafik-lingkar-arus-kas')))
        .painter;
    expect(painter.porsi, [0.5, 0.375, 0.125]);
    for (final (index, label) in [
      (0, 'Sisa saldo'),
      (1, 'Belanja besar'),
      (2, 'Belanja kecil'),
    ]) {
      final titik = find.byKey(ValueKey('titik-grafik-$label'));
      final teks = find.byKey(ValueKey('grafik-keterangan-$label'));
      expect(titik, findsOneWidget);
      expect(tester.widget<Icon>(titik).color, painter.warna[index]);
      final tengah = tester
          .getCenter(find.byKey(const Key('grafik-lingkar-arus-kas')))
          .dx;
      if (tester.getCenter(teks).dx < tengah) {
        expect(
          tester.getTopRight(teks).dx,
          lessThan(tester.getTopLeft(titik).dx),
        );
        expect(
          tester.getTopRight(titik).dx,
          closeTo(tengah - painter.radius - 22, 0.1),
        );
      } else {
        expect(
          tester.getTopRight(titik).dx,
          lessThan(tester.getTopLeft(teks).dx),
        );
        expect(
          tester.getTopLeft(titik).dx,
          closeTo(tengah + painter.radius + 22, 0.1),
        );
      }
      expect(tester.getCenter(titik).dy, closeTo(tester.getCenter(teks).dy, 1));
    }
    expect(find.byKey(const Key('titik-grafik-Bonus besar')), findsNothing);
    expect(
      find.byKey(const ValueKey('persentase-badge-Sisa saldo')),
      findsOneWidget,
    );
    final pemasukan = find.byKey(
      const ValueKey('ringkasan-arus-kas-Sisa saldo'),
    );
    final pengeluaranBesar = find.byKey(
      const ValueKey('ringkasan-arus-kas-Belanja besar'),
    );
    final pengeluaranKecil = find.byKey(
      const ValueKey('ringkasan-arus-kas-Belanja kecil'),
    );
    expect(
      tester.getTopLeft(pemasukan).dy,
      lessThan(tester.getTopLeft(pengeluaranBesar).dy),
    );
    expect(
      tester.getTopLeft(pengeluaranBesar).dy,
      lessThan(tester.getTopLeft(pengeluaranKecil).dy),
    );
    expect(find.text('200'), findsOneWidget);
    expect(find.text('150'), findsOneWidget);
    expect(find.text('50'), findsOneWidget);
    final grafikTotal = find.byKey(const Key('grafik-total-bulan'));
    expect(grafikTotal, findsOneWidget);
    expect(
      tester.getTopLeft(grafikTotal).dy,
      greaterThan(
        tester
            .getBottomLeft(find.byKey(const Key('grafik-lingkar-arus-kas')))
            .dy,
      ),
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('nominal-grafik-Pemasukan'))),
      ),
      'Rp 400',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('nominal-grafik-Pengeluaran'))),
      ),
      'Rp 200',
    );
    expect(find.text('Hutang tidak ditampilkan'), findsNothing);
    expect(find.text('Piutang tidak ditampilkan'), findsNothing);
  });

  for (final contoh in [
    (masuk: 100, keluar: 100, saldo: '0'),
    (masuk: 100, keluar: 150, saldo: '-50'),
    (masuk: 0, keluar: 150, saldo: '-150'),
  ]) {
    testWidgets('monthly graph excludes nonpositive balance for $contoh', (
      WidgetTester tester,
    ) async {
      final tanggal = _tanggal(DateTime.now());
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => [
            if (contoh.masuk > 0)
              {
                'id': 1,
                'judul': 'Gaji',
                'nominal': contoh.masuk,
                'jenis': 'pemasukan',
                'tanggal': tanggal,
              },
            {
              'id': 2,
              'judul': 'Belanja',
              'nominal': contoh.keluar,
              'jenis': 'pengeluaran',
              'tanggal': tanggal,
            },
          ],
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();

      final saldo = find.byKey(const ValueKey('ringkasan-arus-kas-Sisa saldo'));
      expect(
        find.descendant(of: saldo, matching: find.text(contoh.saldo)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: saldo, matching: find.text('0%')),
        findsOneWidget,
      );
      expect(find.text('100%'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('grafik-keterangan-Sisa saldo')),
        findsNothing,
      );
      final dynamic painter = tester
          .widget<CustomPaint>(find.byKey(const Key('grafik-lingkar-arus-kas')))
          .painter;
      expect(painter.porsi, [1.0, 0.0]);
    });
  }

  testWidgets('allows choosing a past date for a transaction', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await tester.tap(find.byKey(const Key('tanggal-transaksi')));
    await tester.pumpAndSettle();
    if (yesterday.month != DateTime.now().month) {
      final datePickerContext = tester.element(find.byType(DatePickerDialog));
      final previousMonthTooltip = MaterialLocalizations.of(datePickerContext)
          .previousMonthTooltip;
      await tester.tap(find.byTooltip(previousMonthTooltip));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('${yesterday.day}').last);
    await tester.tap(find.byType(TextButton).last);
    await tester.pumpAndSettle();

    final tanggal = find.byKey(const Key('tanggal-transaksi'));
    final locale = Localizations.localeOf(tester.element(tanggal)).languageCode;
    expect(
      find.descendant(
        of: tanggal,
        matching: find.text(
          DateFormat('dd MMM yyyy', locale).format(yesterday),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('formats transaction amount and saves its custom category', (
    WidgetTester tester,
  ) async {
    final transactions = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transactions,
        simpanTransaksi: (transaksi) async {
          transactions.add({...transaksi, 'id': 1, 'total_terbayar': 0});
          return 1;
        },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('rekening-transaksi')), findsOneWidget);
    expect(find.text('Diambil dari rekening'), findsOneWidget);
    await tester.tap(find.byKey(const Key('jenis-transaksi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pemasukan').last);
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke rekening'), findsOneWidget);
    await tester.tap(find.byKey(const Key('jenis-transaksi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengeluaran').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('judul-transaksi')), 'Belanja');
    await tester.enterText(
      find.byKey(const Key('nominal-transaksi')),
      '1000000',
    );
    expect(find.text('1.000.000'), findsOneWidget);
    final dropdownKategori = find.byKey(
      const Key('dropdown-kategori-transaksi'),
    );
    await tester.ensureVisible(dropdownKategori);
    await tester.tap(dropdownKategori);
    await tester.pumpAndSettle();
    final kategoriLainnya = find
        .byKey(const ValueKey('pilih-kategori-Lainnya'))
        .last;
    await tester.ensureVisible(kategoriLainnya);
    await tester.tap(kategoriLainnya);
    await tester.pumpAndSettle();
    expect(find.text('Pilih ikon kategori'), findsOneWidget);
    for (final ikon in [
      'agriculture',
      'yard',
      'eco',
      'grass',
      'point_of_sale',
    ]) {
      expect(find.byKey(ValueKey('pilih-ikon-kategori-$ikon')), findsOneWidget);
    }
    final ikonPesawat = find.byKey(
      const ValueKey('pilih-ikon-kategori-flight'),
    );
    await tester.ensureVisible(ikonPesawat);
    await tester.tap(ikonPesawat);
    await tester.pumpAndSettle();
    expect(find.text('Pilih ikon kategori'), findsNothing);
    expect(ikonPesawat, findsNothing);
    await tester.enterText(
      find.byKey(const Key('kategori-transaksi')),
      'Belanja dapur',
    );
    await tester.ensureVisible(find.text('Simpan Catatan'));
    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);

    expect(transactions.single['nominal'], 1000000);
    expect(transactions.single['kategori'], 'Belanja dapur');
    expect(transactions.single['kategori_ikon'], 'flight');
    expect(transactions.single['rekening_id'], 1);
    expect(transactions.single['dibuat_pada'], isA<String>());
    final transaksiHarian = find.byKey(const ValueKey('transaksi-harian-1'));
    expect(
      find.descendant(of: transaksiHarian, matching: find.text('Belanja')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: transaksiHarian,
        matching: find.text(DateFormat('dd', 'id_ID').format(DateTime.now())),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: transaksiHarian,
        matching: find.text(
          DateFormat('MMM yyyy', 'id_ID').format(DateTime.now()).toUpperCase(),
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: transaksiHarian, matching: find.text('Rp 1.000.000')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: transaksiHarian,
        matching: find.text('Belanja dapur'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: transaksiHarian, matching: find.byIcon(Icons.flight)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: transaksiHarian,
        matching: find.textContaining('Kategori:'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: transaksiHarian,
        matching: find.textContaining('Keterangan:'),
      ),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('edit-transaksi-1')), findsNothing);
  });

  testWidgets('saves a selected default category with its category icon', (
    WidgetTester tester,
  ) async {
    final transactions = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transactions,
        simpanTransaksi: (transaksi) async {
          transactions.add({...transaksi, 'id': 1});
          return 1;
        },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('judul-transaksi')), 'Sarapan');
    await tester.enterText(find.byKey(const Key('nominal-transaksi')), '25000');
    final dropdownKategori = find.byKey(
      const Key('dropdown-kategori-transaksi'),
    );
    await tester.ensureVisible(dropdownKategori);
    await tester.tap(dropdownKategori);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pilih-kategori-Makanan & Minuman')).last,
        matching: find.text(labelAplikasi['Makanan & Minuman']!.id),
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('pilih-kategori-Makanan & Minuman')).last,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan Catatan'));
    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);

    expect(transactions.single['kategori'], 'Makanan & Minuman');
    expect(transactions.single['kategori_ikon'], 'restaurant');
    final transaksiHarian = find.byKey(const ValueKey('transaksi-harian-1'));
    expect(
      find.descendant(
        of: transaksiHarian,
        matching: find.text('Makanan & Minuman'),
      ),
      findsOneWidget,
    );
    final ikonKategori = find.descendant(
      of: transaksiHarian,
      matching: find.byIcon(Icons.restaurant),
    );
    expect(ikonKategori, findsOneWidget);
    expect(tester.widget<Icon>(ikonKategori).color, Colors.white);
    final latarKategori = tester
        .widget<CircleAvatar>(
          find.descendant(
            of: transaksiHarian,
            matching: find.byType(CircleAvatar),
          ),
        )
        .backgroundColor!;
    expect(
      _kontrasWarna(Colors.white, latarKategori),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      find.descendant(
        of: transaksiHarian,
        matching: find.byIcon(Icons.arrow_downward),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: transaksiHarian,
        matching: find.byIcon(Icons.arrow_upward),
      ),
      findsNothing,
    );
  });

  testWidgets('edits a custom category through the dropdown', (
    WidgetTester tester,
  ) async {
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Belanja',
        'nominal': 25000,
        'jenis': 'pengeluaran',
        'kategori': 'Lainnya',
        'kategori_ikon': 'flight',
        'tanggal': _tanggal(DateTime.now()),
        'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transactions,
        ubahTransaksi: (id, changes) async {
          transactions[0] = {...transactions[0], ...changes};
          return 1;
        },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('transaksi-harian-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('edit-transaksi-1')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextField>(find.byKey(const Key('kategori-transaksi')))
          .controller!
          .text,
      'Lainnya',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('ubah-ikon-kategori')),
        matching: find.byIcon(Icons.flight),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const Key('ubah-ikon-kategori')));
    await tester.tap(find.byKey(const Key('ubah-ikon-kategori')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pilih-ikon-kategori-home')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('ubah-ikon-kategori')),
        matching: find.byIcon(Icons.home),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(const Key('simpan-perubahan-transaksi')),
    );
    await tester.tap(find.byKey(const Key('simpan-perubahan-transaksi')));
    await tester.pumpAndSettle();
    expect(transactions.single['kategori'], 'Lainnya');
    expect(transactions.single['kategori_ikon'], 'home');

    await tester.tap(find.byKey(const ValueKey('edit-transaksi-1')));
    await tester.pumpAndSettle();

    final dropdown = find.byKey(const Key('dropdown-kategori-transaksi'));
    await tester.ensureVisible(dropdown);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('pilih-kategori-Transportasi')).last,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kategori-transaksi')), findsNothing);
    await tester.ensureVisible(
      find.byKey(const Key('simpan-perubahan-transaksi')),
    );
    await tester.tap(find.byKey(const Key('simpan-perubahan-transaksi')));
    await tester.pumpAndSettle();
    expect(transactions.single['kategori'], 'Transportasi');
    expect(transactions.single['kategori_ikon'], 'directions_car');
  });

  testWidgets('debt and receivable entries separate purpose and person', (
    WidgetTester tester,
  ) async {
    final transactions = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transactions,
        simpanTransaksi: (transaksi) async {
          transactions.add({...transaksi, 'id': 1, 'total_terbayar': 0});
          return 1;
        },
        ubahTransaksi: (id, perubahan) async {
          expect(id, 1);
          transactions[0] = {...transactions[0], ...perubahan};
          return 1;
        },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('judul-transaksi')), findsOneWidget);
    expect(find.byKey(const Key('kategori-transaksi')), findsNothing);
    await tester.tap(find.byKey(const Key('jenis-transaksi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Piutang (Orang Pinjam)').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kategori-transaksi')), findsNothing);

    await tester.enterText(
      find.byKey(const Key('judul-transaksi')),
      'Biaya pendidikan',
    );
    await tester.enterText(
      find.byKey(const Key('nama-orang-transaksi')),
      'Budi',
    );
    await tester.enterText(find.byKey(const Key('nominal-transaksi')), '50000');
    await tester.ensureVisible(find.text('Simpan Catatan'));
    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);

    expect(transactions.single['jenis'], 'piutang');
    expect(transactions.single['nominal'], 50000);
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang')));
    await tester.pumpAndSettle();
    expect(transactions.single['jenis'], 'piutang');
    expect(transactions.single['judul'], 'Biaya pendidikan');
    expect(transactions.single['nama_orang'], 'Budi');
    expect(transactions.single['kategori'], isNull);
    expect(find.textContaining('Biaya pendidikan'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Tanpa kategori'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('hutang-piutang-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nama-orang-transaksi')), findsNothing);
    expect(find.byKey(const Key('jenis-transaksi')), findsNothing);
    await tester.enterText(
      find.byKey(const Key('judul-transaksi')),
      'Biaya kuliah',
    );
    await tester.tap(find.byKey(const Key('simpan-perubahan-transaksi')));
    await tester.pumpAndSettle();
    expect(transactions.single['nama_orang'], 'Budi');
    expect(transactions.single['judul'], 'Biaya kuliah');
  });

  for (final jenis in ['hutang', 'piutang']) {
    testWidgets('adding $jenis from person detail supports installments', (
      tester,
    ) async {
      final transactions = <Map<String, dynamic>>[
        {
          'id': 1,
          'judul': 'Tagihan awal',
          'nama_orang': 'Budi',
          'nominal': 100,
          'jenis': jenis,
          'tanggal': _tanggal(DateTime.now()),
          'lunas': 0,
          'total_terbayar': 0,
          'siklus_tagihan': 0,
        },
      ];
      final jadwal = <Map<String, dynamic>>[];
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => transactions,
          muatJadwalAngsuran: () async => jadwal,
          simpanTransaksi: (transaksi) async {
            transactions.add({...transaksi, 'id': 2, 'total_terbayar': 0});
            final rencana =
                transaksi['jadwal_angsuran'] as List<Map<String, dynamic>>;
            for (var i = 0; i < rencana.length; i++) {
              jadwal.add({
                ...rencana[i],
                'id': i + 1,
                'transaksi_id': 2,
                'nomor': i + 1,
                'angsuran_id': null,
              });
            }
            return 2;
          },
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hutang'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('grup-tagihan-budi-$jenis')));
      await tester.pumpAndSettle();

      final tombolBayar = jenis == 'hutang' ? 'memberi' : 'terima';
      await tester.tap(find.byKey(ValueKey('$tombolBayar-tagihan-budi')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sistem-cicilan')), findsNothing);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      final tombolTambah = jenis == 'hutang' ? 'terima' : 'memberi';
      await tester.tap(find.byKey(ValueKey('$tombolTambah-tagihan-budi')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('keterangan-arus-tagihan')),
        'Tagihan cicilan',
      );
      await tester.enterText(
        find.byKey(const Key('nominal-arus-tagihan')),
        '100',
      );
      await tester.tap(find.byKey(const Key('sistem-cicilan')));
      await tester.pumpAndSettle();
      final simpan = find.byKey(const Key('simpan-arus-tagihan'));
      await tester.ensureVisible(simpan);
      await tester.tap(simpan);
      await tester.pumpAndSettle();
      await _konfirmasiJikaMuncul(tester);
      expect(
        find.text('Isi jadwal cicilan yang valid (maksimal 600 bulan).'),
        findsOneWidget,
      );
      expect(transactions, hasLength(1));

      final uangMuka = find.byKey(const Key('uang-muka-transaksi'));
      await tester.ensureVisible(uangMuka);
      await tester.enterText(uangMuka, jenis == 'hutang' ? '30' : '10');
      if (jenis == 'hutang') {
        await tester.tap(find.byKey(const Key('metode-jadwal-cicilan')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tentukan sendiri').last);
        await tester.pumpAndSettle();
      }
      final jumlah = find.byKey(const Key('jumlah-bulan-cicilan'));
      await tester.ensureVisible(jumlah);
      await tester.enterText(jumlah, '3');
      if (jenis == 'hutang') {
        final bulanan = find.byKey(const Key('nominal-cicilan-bulanan'));
        await tester.ensureVisible(bulanan);
        await tester.enterText(bulanan, '40');
      }
      await tester.pumpAndSettle();
      expect(find.text('Jadwal cicilan (3 bulan)'), findsOneWidget);
      if (jenis == 'hutang') {
        final bulanan = find.byKey(const Key('nominal-cicilan-bulanan'));
        await tester.ensureVisible(bulanan);
        await tester.enterText(bulanan, '10');
        await tester.ensureVisible(simpan);
        await tester.tap(simpan);
        await tester.pumpAndSettle();
        await _konfirmasiJikaMuncul(tester);
        expect(
          find.text('Isi jadwal cicilan yang valid (maksimal 600 bulan).'),
          findsOneWidget,
        );
        expect(transactions, hasLength(1));
        await tester.ensureVisible(bulanan);
        await tester.enterText(bulanan, '40');
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(simpan);
      await tester.tap(simpan);
      await tester.pumpAndSettle();
      await _konfirmasiJikaMuncul(tester);

      expect(transactions, hasLength(2));
      expect(transactions.last['jenis'], jenis);
      expect(transactions.last['nominal'], 100);
      expect(transactions.last['uang_muka'], jenis == 'hutang' ? 30 : 10);
      expect(transactions.last['catat_uang_muka'], isTrue);
      expect(transactions.last['pengaruhi_saldo'], 1);
      expect(transactions.last['rekening_id'], 1);
      expect(transactions.last['bunga_cicilan'], jenis == 'hutang' ? 20 : 0);
      expect(jadwal.map((item) => item['nominal']), [30, 30, 30]);
      await tester.tap(find.byKey(const ValueKey('jadwal-tagihan-2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tab-jadwal')), findsOneWidget);
      expect(find.byKey(const Key('tab-riwayat')), findsOneWidget);
    });
  }

  testWidgets('new transaction can record a down payment without cash impact', (
    tester,
  ) async {
    final transactions = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transactions,
        simpanTransaksi: (transaksi) async {
          transactions.add({...transaksi, 'id': 1, 'total_terbayar': 20});
          return 1;
        },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    final pengaruh = find.byKey(const Key('pengaruhi-saldo-tagihan'));
    expect(tester.widget<SwitchListTile>(pengaruh).value, isTrue);
    expect(find.byKey(const Key('rekening-tagihan')), findsOneWidget);
    await tester.tap(pengaruh);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rekening-tagihan')), findsNothing);
    await tester.enterText(find.byKey(const Key('judul-transaksi')), 'Cicilan');
    await tester.enterText(
      find.byKey(const Key('nama-orang-transaksi')),
      'Budi',
    );
    await tester.enterText(find.byKey(const Key('nominal-transaksi')), '100');
    await tester.ensureVisible(find.byKey(const Key('sistem-cicilan')));
    await tester.tap(find.byKey(const Key('sistem-cicilan')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('uang-muka-transaksi')));
    await tester.enterText(find.byKey(const Key('uang-muka-transaksi')), '20');
    await tester.ensureVisible(find.byKey(const Key('jumlah-bulan-cicilan')));
    await tester.enterText(find.byKey(const Key('jumlah-bulan-cicilan')), '2');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan Catatan'));
    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);
    expect(transactions.single['pengaruhi_saldo'], 0);
    expect(transactions.single['rekening_id'], isNull);
    expect(transactions.single['uang_muka'], 20);
    expect(transactions.single['catat_uang_muka'], isTrue);
  });

  testWidgets('person detail forwards a disabled cash option for new debt', (
    tester,
  ) async {
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Lama',
        'nama_orang': 'Budi',
        'nominal': 100,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 0,
        'siklus_tagihan': 0,
      },
    ];
    var disimpan = false;
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => transactions,
        catatArusTagihan:
            ({
              required namaOrang,
              required jenis,
              required terima,
              required nominal,
              required tanggal,
              required keterangan,
              int? siklusTagihan,
              int pengaruhiSaldo = 0,
              int? rekeningId,
              String? buktiPembayaran,
            }) async {
              expect(pengaruhiSaldo, 0);
              expect(rekeningId, isNull);
              disimpan = true;
            },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('tagihan-belum-dibayar')),
        matching: find.text('Belum Lunas'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('tagihan-sudah-dibayar')),
        matching: find.text('Lunas'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-hutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('terima-tagihan-budi')));
    await tester.pumpAndSettle();
    final pengaruh = find.byKey(const Key('pengaruhi-saldo-tagihan'));
    expect(tester.widget<SwitchListTile>(pengaruh).value, isTrue);
    await tester.tap(pengaruh);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rekening-tagihan')), findsNothing);
    await tester.enterText(
      find.byKey(const Key('keterangan-arus-tagihan')),
      'Tambahan',
    );
    await tester.enterText(find.byKey(const Key('nominal-arus-tagihan')), '20');
    await tester.ensureVisible(find.byKey(const Key('simpan-arus-tagihan')));
    await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);
    expect(disimpan, isTrue);
  });

  testWidgets('cash option and down payment help use English labels', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'pengaturan_bahasa': 'en'});
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Affect account balance / cash flow'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('sistem-cicilan')));
    await tester.tap(find.byKey(const Key('sistem-cicilan')));
    await tester.pumpAndSettle();
    expect(
      find.text('The down payment is recorded as a payment when saved.'),
      findsOneWidget,
    );
  });

  testWidgets('down payment does not consume an installment history number', (
    tester,
  ) async {
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Cicilan',
            'nama_orang': 'Budi',
            'nominal': 100,
            'jenis': 'hutang',
            'tanggal': '2026-01-01',
            'lunas': 0,
            'total_terbayar': 60,
            'uang_muka': 20,
          },
        ],
        muatAngsuran: () async => [
          {
            'id': 1,
            'transaksi_id': 1,
            'nominal': 20,
            'tanggal': '2026-01-01',
            'keterangan': 'DP',
            'gunakan_nomor_urut': 0,
          },
          {
            'id': 2,
            'transaksi_id': 1,
            'nominal': 40,
            'tanggal': '2026-02-01',
            'gunakan_nomor_urut': 1,
          },
        ],
        muatJadwalAngsuran: () async => [
          {
            'id': 1,
            'transaksi_id': 1,
            'nomor': 1,
            'nominal': 40,
            'tanggal_jatuh_tempo': '2026-02-01',
            'angsuran_id': 2,
          },
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-hutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jadwal-tagihan-1')));
    await tester.pumpAndSettle();
    final tabRiwayat = find.byKey(const Key('tab-riwayat'));
    await tester.ensureVisible(tabRiwayat);
    await tester.tap(tabRiwayat);
    await tester.pumpAndSettle();
    expect(find.text('DP'), findsOneWidget);
    final nomor = find.byKey(const ValueKey('nomor-cicilan-2'));
    expect(_bacaDataText(tester.widget(nomor)), '1');
  });

  testWidgets('adding installments from a paid person opens the new cycle', (
    tester,
  ) async {
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Piutang lama',
        'nama_orang': 'Budi',
        'nominal': 100,
        'jenis': 'piutang',
        'tanggal': '2020-01-01',
        'lunas': 1,
        'total_terbayar': 100,
        'siklus_tagihan': 0,
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => transactions,
        simpanTransaksi: (transaksi) async {
          transactions.add({
            ...transaksi,
            'id': 2,
            'total_terbayar': 0,
            'siklus_tagihan': 1,
          });
          return 2;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('memberi-tagihan-budi')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('keterangan-arus-tagihan')),
      'Piutang baru',
    );
    await tester.enterText(
      find.byKey(const Key('nominal-arus-tagihan')),
      '100',
    );
    await tester.tap(find.byKey(const Key('sistem-cicilan')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('jumlah-bulan-cicilan')));
    await tester.enterText(find.byKey(const Key('jumlah-bulan-cicilan')), '2');
    await tester.pumpAndSettle();
    final simpan = find.byKey(const Key('simpan-arus-tagihan'));
    await tester.ensureVisible(simpan);
    await tester.tap(simpan);
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);

    expect(
      find.byKey(const ValueKey('detail-orang-budi-piutang')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-piutang-1')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang-1')));
    await tester.pumpAndSettle();
    expect(find.text('Piutang baru'), findsOneWidget);
    expect(find.text('Piutang lama'), findsNothing);
  });

  testWidgets('receiving money creates a new debt for a listed person', (
    WidgetTester tester,
  ) async {
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Pinjaman awal',
        'nama_orang': 'Budi',
        'nominal': 50000,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 0,
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transactions,
        catatArusTagihan:
            ({
              required namaOrang,
              required jenis,
              required terima,
              required nominal,
              required tanggal,
              required keterangan,
              int? siklusTagihan,
              int pengaruhiSaldo = 0,
              int? rekeningId,
              String? buktiPembayaran,
            }) async {
              expect(jenis, 'hutang');
              expect(terima, isTrue);
              expect(pengaruhiSaldo, 1);
              expect(rekeningId, 1);
              transactions.add({
                'id': 2,
                'judul': keterangan,
                'nama_orang': namaOrang,
                'jenis': 'hutang',
                'nominal': nominal,
                'tanggal': tanggal,
                'lunas': 0,
                'total_terbayar': 0,
              });
            },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-hutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('terima-tagihan-budi')));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Hutang'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('keterangan-arus-tagihan')),
      'Pinjaman tambahan',
    );
    await tester.enterText(
      find.byKey(const Key('nominal-arus-tagihan')),
      '25000',
    );
    await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);

    expect(transactions, hasLength(2));
    expect(transactions.last['jenis'], 'hutang');
    expect(transactions.last['nama_orang'], 'Budi');
    expect(transactions.last['judul'], 'Pinjaman tambahan');
    expect(
      find.byKey(const ValueKey('detail-orang-budi-hutang')),
      findsOneWidget,
    );
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Pinjaman awal'), findsOneWidget);
    expect(find.text('Pinjaman tambahan'), findsOneWidget);
  });

  testWidgets('Memberikan pays a non-installment debt into the paid list', (
    WidgetTester tester,
  ) async {
    final transaction = <String, dynamic>{
      'id': 1,
      'judul': 'Pinjaman awal',
      'nama_orang': 'Budi',
      'nominal': 50000,
      'jenis': 'hutang',
      'tanggal': _tanggal(DateTime.now()),
      'lunas': 0,
      'total_terbayar': 0,
    };
    var calls = 0;
    final pembayaranKelompok = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [transaction],
        muatPembayaranKelompok: () async => pembayaranKelompok,
        catatArusTagihan:
            ({
              required namaOrang,
              required jenis,
              required terima,
              required nominal,
              required tanggal,
              required keterangan,
              int? siklusTagihan,
              int pengaruhiSaldo = 0,
              int? rekeningId,
              String? buktiPembayaran,
            }) async {
              calls++;
              expect(namaOrang, 'Budi');
              expect(jenis, 'hutang');
              expect(terima, isFalse);
              expect(nominal, 50000);
              expect(keterangan, 'Pembayaran');
              pembayaranKelompok.add({
                'id': 1,
                'nama_kunci': 'budi',
                'jenis': jenis,
                'siklus_tagihan': siklusTagihan ?? 0,
                'nominal': nominal,
                'keterangan': keterangan,
                'tanggal': tanggal,
                'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
              });
            },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-hutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('memberi-tagihan-budi')));
    await tester.pumpAndSettle();

    expect(find.text('Bayar Hutang non-cicilan'), findsOneWidget);
    expect(find.byKey(const Key('keterangan-arus-tagihan')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('keterangan-arus-tagihan')),
      '  ',
    );
    await tester.enterText(
      find.byKey(const Key('nominal-arus-tagihan')),
      '50000',
    );
    await tester.ensureVisible(find.byKey(const Key('simpan-arus-tagihan')));
    await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);

    expect(calls, 1);
    expect(find.text('Pinjaman awal'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pembayaran-kelompok-1')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pembayaran-kelompok-1')),
        matching: find.text('Pembayaran'),
      ),
      findsOneWidget,
    );
    expect(transaction['lunas'], 0);
  });

  testWidgets(
    'group payment reduces balance without changing individual debts',
    (tester) async {
      final transactions = <Map<String, dynamic>>[
        {
          'id': 1,
          'judul': 'Pertama',
          'nama_orang': 'Budi',
          'nominal': 100,
          'jenis': 'hutang',
          'tanggal': '2020-01-01',
          'lunas': 0,
          'total_terbayar': 0,
        },
        {
          'id': 2,
          'judul': 'Kedua',
          'nama_orang': 'Budi',
          'nominal': 50,
          'jenis': 'hutang',
          'tanggal': '2020-02-01',
          'lunas': 0,
          'total_terbayar': 0,
        },
      ];
      final payments = <Map<String, dynamic>>[];
      await tester.pumpWidget(
        AplikasiKeuangan(
          keamanan: _keamananPalsu(),
          muatTransaksi: () async => transactions,
          muatPembayaranKelompok: () async => payments,
          catatArusTagihan:
              ({
                required namaOrang,
                required jenis,
                required terima,
                required nominal,
                required tanggal,
                required keterangan,
                int? siklusTagihan,
                int pengaruhiSaldo = 0,
                int? rekeningId,
                String? buktiPembayaran,
              }) async {
                payments.add({
                  'id': payments.length + 1,
                  'nama_kunci': 'budi',
                  'jenis': jenis,
                  'siklus_tagihan': siklusTagihan ?? 0,
                  'nominal': nominal,
                  'tanggal': tanggal,
                  'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
                });
              },
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hutang'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-hutang')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('memberi-tagihan-budi')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('nominal-arus-tagihan')),
        '60',
      );
      await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
      await tester.pumpAndSettle();
      await _konfirmasiJikaMuncul(tester);
      expect(
        _bacaDataText(
          tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
        ),
        'Rp 90',
      );
      expect(
        transactions.every(
          (item) => item['lunas'] == 0 && item['total_terbayar'] == 0,
        ),
        isTrue,
      );
      await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('pembayaran-kelompok-1')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('tagihan-belum-dibayar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('memberi-tagihan-budi')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('nominal-arus-tagihan')),
        '90',
      );
      await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
      await tester.pumpAndSettle();
      await _konfirmasiJikaMuncul(tester);
      expect(
        _bacaDataText(
          tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
        ),
        'Rp 0',
      );
      transactions.first['ditandai_lunas'] = 1;
      await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
      await tester.pumpAndSettle();
      expect(find.text('Kredit kelompok: Rp 100'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('grup-tagihan-budi-hutang')),
        findsOneWidget,
      );
    },
  );

  testWidgets('group payment does not reduce scheduled debt in reports', (
    tester,
  ) async {
    final tanggal = _tanggal(DateTime.now());
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Tanpa jadwal',
            'nama_orang': 'Budi',
            'nominal': 100,
            'jenis': 'hutang',
            'tanggal': tanggal,
            'lunas': 0,
            'total_terbayar': 0,
          },
          {
            'id': 2,
            'judul': 'Dengan jadwal',
            'nama_orang': 'Budi',
            'nominal': 80,
            'jenis': 'hutang',
            'tanggal': tanggal,
            'lunas': 0,
            'total_terbayar': 0,
          },
        ],
        muatJadwalAngsuran: () async => [
          {'id': 1, 'transaksi_id': 2, 'nominal': 80},
        ],
        muatPembayaranKelompok: () async => [
          {
            'id': 1,
            'nama_kunci': 'budi',
            'jenis': 'hutang',
            'siklus_tagihan': 0,
            'nominal': 60,
            'tanggal': tanggal,
            'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
          },
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('nominal-grafik-Hutang'))),
      ),
      'Rp 120',
    );
  });

  testWidgets('piutang actions add receivables and record payments', (
    tester,
  ) async {
    final payments = <Map<String, dynamic>>[];
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Piutang awal',
        'nama_orang': 'Budi',
        'nominal': 100,
        'jenis': 'piutang',
        'tanggal': '2020-01-01',
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 2,
        'judul': 'Hutang awal',
        'nama_orang': 'Budi',
        'nominal': 200,
        'jenis': 'hutang',
        'tanggal': '2020-01-01',
        'lunas': 0,
        'total_terbayar': 0,
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => transactions,
        muatPembayaranKelompok: () async => payments,
        catatArusTagihan:
            ({
              required namaOrang,
              required jenis,
              required terima,
              required nominal,
              required tanggal,
              required keterangan,
              int? siklusTagihan,
              int pengaruhiSaldo = 0,
              int? rekeningId,
              String? buktiPembayaran,
            }) async {
              expect(namaOrang, 'Budi');
              expect(jenis, 'piutang');
              if (terima) {
                expect(
                  keterangan,
                  payments.isEmpty ? 'Bayar sekolah' : 'Pembayaran',
                );
                payments.add({
                  'id': payments.length + 1,
                  'nama_kunci': 'budi',
                  'jenis': jenis,
                  'siklus_tagihan': siklusTagihan ?? 0,
                  'nominal': nominal,
                  'keterangan': keterangan,
                  'tanggal': tanggal,
                  'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
                });
              } else {
                expect(nominal, 30);
                transactions.add({
                  'id': 3,
                  'judul': keterangan,
                  'nama_orang': namaOrang,
                  'nominal': nominal,
                  'jenis': jenis,
                  'tanggal': tanggal,
                  'lunas': 0,
                  'total_terbayar': 0,
                });
              }
            },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('terima-tagihan-budi')));
    await tester.pumpAndSettle();
    expect(find.text('Bayar Piutang non-cicilan'), findsOneWidget);
    expect(find.byKey(const Key('keterangan-arus-tagihan')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('keterangan-arus-tagihan')),
      '  Bayar sekolah  ',
    );
    await tester.enterText(find.byKey(const Key('nominal-arus-tagihan')), '40');
    await tester.ensureVisible(find.byKey(const Key('simpan-arus-tagihan')));
    await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-0'))),
      ),
      'Rp 100',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-1'))),
      ),
      'Rp 40',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
      ),
      'Rp 60',
    );
    expect(find.byKey(const ValueKey('hutang-piutang-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    final payment = find.byKey(const ValueKey('pembayaran-kelompok-1'));
    expect(payment, findsOneWidget);
    expect(
      find.descendant(of: payment, matching: find.text('Rp 40')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: payment, matching: find.text('Bayar sekolah')),
      findsOneWidget,
    );
    expect(find.text('Pembayaran kelompok non-cicilan'), findsNothing);
    expect(
      find.text(
        'Pembayaran kelompok tidak mengubah status tagihan individual.',
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: payment,
        matching: find.text(
          DateFormat(
            'dd MMM yyyy',
            'id',
          ).format(DateTime.parse(payments.single['tanggal'] as String)),
        ),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('hapus-tagihan-1')), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-piutang')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-hutang')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(payment, findsOneWidget);
    await tester.tap(find.byKey(const Key('tagihan-belum-dibayar')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('memberi-tagihan-budi')));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Piutang'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('keterangan-arus-tagihan')),
      'Piutang tambahan',
    );
    await tester.enterText(find.byKey(const Key('nominal-arus-tagihan')), '30');
    await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);
    expect(transactions.last['jenis'], 'piutang');
    expect(transactions[1]['total_terbayar'], 0);
    expect(find.text('Piutang tambahan'), findsOneWidget);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-0'))),
      ),
      'Rp 130',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
      ),
      'Rp 90',
    );
    await tester.tap(find.byKey(const ValueKey('terima-tagihan-budi')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('nominal-arus-tagihan')), '60');
    await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);
    expect(transactions.first['nominal'], 100);
    expect(find.byKey(const ValueKey('hutang-piutang-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('hutang-piutang-3')), findsOneWidget);
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pembayaran-kelompok-1')), findsOneWidget);
    final secondPayment = find.byKey(const ValueKey('pembayaran-kelompok-2'));
    expect(
      find.descendant(of: secondPayment, matching: find.text('Rp 60')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('hutang-piutang-1')), findsNothing);
  });

  testWidgets(
    'repayment chart respects cycles, credit, installments and type',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final tanggal = _tanggal(DateTime.now());
      await tester.pumpWidget(
        AplikasiKeuangan(
          keamanan: _keamananPalsu(),
          muatTransaksi: () async => [
            {
              'id': 1,
              'judul': 'Cicilan',
              'nama_orang': 'Budi',
              'jenis': 'hutang',
              'nominal': 1000,
              'bunga_cicilan': 200,
              'total_terbayar': 300,
              'siklus_tagihan': 0,
              'tanggal': tanggal,
            },
            {
              'id': 2,
              'judul': 'Non-cicilan',
              'nama_orang': ' BUDI ',
              'jenis': 'hutang',
              'nominal': 300,
              'total_terbayar': 0,
              'siklus_tagihan': 0,
              'tanggal': tanggal,
            },
            {
              'id': 3,
              'judul': 'Siklus baru',
              'nama_orang': 'Budi',
              'jenis': 'hutang',
              'nominal': 400,
              'total_terbayar': 0,
              'siklus_tagihan': 1,
              'tanggal': tanggal,
            },
            {
              'id': 4,
              'judul': 'Lunas manual',
              'nama_orang': 'Ani',
              'jenis': 'hutang',
              'nominal': 100,
              'ditandai_lunas': 1,
              'total_terbayar': 0,
              'tanggal': tanggal,
            },
            {
              'id': 5,
              'judul': 'Piutang',
              'nama_orang': 'Cici',
              'jenis': 'piutang',
              'nominal': 1000,
              'total_terbayar': 250,
              'tanggal': tanggal,
            },
          ],
          muatAngsuran: () async => [
            {'id': 1, 'transaksi_id': 1, 'nominal': 200, 'tanggal': tanggal},
            {'id': 2, 'transaksi_id': 1, 'nominal': 100, 'tanggal': tanggal},
            {'id': 3, 'transaksi_id': 5, 'nominal': 250, 'tanggal': tanggal},
          ],
          muatJadwalAngsuran: () async => [
            {'id': 1, 'transaksi_id': 1},
          ],
          muatPembayaranKelompok: () async => [
            {
              'id': 1,
              'nama_kunci': 'budi',
              'jenis': 'hutang',
              'siklus_tagihan': 0,
              'nominal': 500,
              'tanggal': tanggal,
            },
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hutang'));
      await tester.pumpAndSettle();
      expect(
        _bacaDataText(
          tester.widget(find.byKey(const Key('grafik-pelunasan-dibayar'))),
        ),
        'Rp 900',
      );
      expect(
        _bacaDataText(
          tester.widget(find.byKey(const Key('grafik-pelunasan-sisa'))),
        ),
        'Rp 1.300',
      );
      final kartu = find.byKey(const Key('kartu-grafik-pelunasan'));
      for (final teks in [
        'Sudah dibayar',
        'Sisa tagihan',
        '(40,9%)',
        '(59,1%)',
      ]) {
        expect(
          find.descendant(of: kartu, matching: find.text(teks)),
          findsOneWidget,
        );
      }
      expect(find.text('Kredit kelompok: Rp 200'), findsOneWidget);
      expect(
        find.text('Termasuk tagihan yang ditandai lunas manual.'),
        findsOneWidget,
      );
      expect(find.text('40,9%'), findsOneWidget);
      final dynamic painter = tester
          .widget<CustomPaint>(find.byKey(const Key('grafik-pelunasan')))
          .painter;
      expect(painter.porsi[0], closeTo(900 / 2200, 0.00001));
      expect(painter.porsi[1], closeTo(1300 / 2200, 0.00001));

      await tester.tap(find.byKey(const Key('grafik-pelunasan-jenis-piutang')));
      await tester.pumpAndSettle();
      expect(
        _bacaDataText(
          tester.widget(find.byKey(const Key('grafik-pelunasan-dibayar'))),
        ),
        'Rp 250',
      );
      expect(
        _bacaDataText(
          tester.widget(find.byKey(const Key('grafik-pelunasan-sisa'))),
        ),
        'Rp 750',
      );
      for (final teks in ['(25%)', '(75%)']) {
        expect(
          find.descendant(of: kartu, matching: find.text(teks)),
          findsOneWidget,
        );
      }
      expect(
        find.byKey(const ValueKey('grup-tagihan-budi-hutang')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-hutang')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(const Key('progres-pelunasan-orang')),
            )
            .value,
        closeTo(800 / 1700, 0.00001),
      );
      expect(find.text('Progres pelunasan: 47,1%'), findsOneWidget);
      expect(
        _bacaDataText(
          tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
        ),
        'Rp 900',
      );
      expect(find.text('Kredit kelompok: Rp 200'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('grup-tagihan-budi-hutang-1')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(const Key('progres-pelunasan-orang')),
            )
            .value,
        0,
      );
    },
  );

  testWidgets('repayment chart handles no obligations and reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: AplikasiKeuangan(
          keamanan: _keamananPalsu(),
          muatTransaksi: () async => [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada tagihan untuk ditampilkan.'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    final dynamic painter = tester
        .widget<CustomPaint>(find.byKey(const Key('grafik-pelunasan')))
        .painter;
    expect(painter.adaTransaksi, isFalse);
    expect(painter.porsi, [0.0, 0.0]);
    expect(painter.progres, 1.0);
    await tester.tap(find.byKey(const Key('grafik-pelunasan-jenis-piutang')));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada tagihan untuk ditampilkan.'), findsOneWidget);
  });

  for (final ukuran in [
    (lebar: 320.0, bahasa: 'id', vertikal: true),
    (lebar: 800.0, bahasa: 'en', vertikal: false),
  ]) {
    testWidgets(
      'repayment chart keeps long amounts readable at ${ukuran.lebar}',
      (tester) async {
        tester.view.physicalSize = Size(ukuran.lebar, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({
          'pengaturan_bahasa': ukuran.bahasa,
          'pengaturan_ukuran_teks': 'large',
        });
        await tester.pumpWidget(
          AplikasiKeuangan(
            keamanan: _keamananPalsu(),
            muatTransaksi: () async => [
              {
                'id': 1,
                'judul': 'Tagihan',
                'nama_orang': 'Budi',
                'jenis': 'hutang',
                'nominal': 123456789012,
                'total_terbayar': 0,
                'tanggal': _tanggal(DateTime.now()),
              },
            ],
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hutang'));
        await tester.pumpAndSettle();

        final kartu = find.byKey(const Key('kartu-grafik-pelunasan'));
        final grafik = find.byKey(const Key('grafik-pelunasan'));
        final label = find.descendant(
          of: kartu,
          matching: find.text(
            ukuran.bahasa == 'id' ? 'Sisa tagihan' : 'Remaining balance',
          ),
        );
        final nominal = find.byKey(const Key('grafik-pelunasan-sisa'));
        expect(label, findsOneWidget);
        expect(_bacaDataText(tester.widget(nominal)), 'Rp 123.456.789.012');
        expect(
          tester.getTopLeft(nominal).dy,
          greaterThan(tester.getTopLeft(label).dy),
        );
        final teksNominal = find.descendant(
          of: nominal,
          matching: find.byType(Text),
        );
        final paragraf = tester.renderObject<RenderParagraph>(teksNominal);
        final kotak = paragraf.getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: _bacaDataText(tester.widget(nominal))!.length,
          ),
        );
        expect(
          kotak.map((box) => box.top).toSet(),
          hasLength(1),
          reason:
              'nominal=${tester.getRect(nominal)} grafik=${tester.getRect(grafik)} kartu=${tester.getRect(kartu)}',
        );
        if (ukuran.vertikal) {
          expect(
            tester.getBottomLeft(grafik).dy,
            lessThan(tester.getTopLeft(label).dy),
          );
        } else {
          expect(
            tester.getTopRight(grafik).dx,
            lessThan(tester.getTopLeft(label).dx),
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('repayment progress updates after data refresh', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tanggal = _tanggal(DateTime.now());
    final transaksi = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Tagihan',
        'nama_orang': 'Budi',
        'jenis': 'hutang',
        'nominal': 100,
        'total_terbayar': 0,
        'tanggal': tanggal,
      },
    ];
    final angsuran = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => transaksi,
        muatAngsuran: () async => angsuran,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-hutang')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const Key('progres-pelunasan-orang')),
          )
          .value,
      0,
    );
    transaksi.first['total_terbayar'] = 30;
    angsuran.add({
      'id': 1,
      'transaksi_id': 1,
      'nominal': 30,
      'tanggal': tanggal,
    });
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const Key('progres-pelunasan-orang')),
          )
          .value,
      closeTo(0.3, 0.00001),
    );
    transaksi.first['ditandai_lunas'] = 1;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const Key('progres-pelunasan-orang')),
          )
          .value,
      1,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const Key('grafik-pelunasan-dibayar'))),
      ),
      'Rp 100',
    );
    expect(
      find.text('Termasuk tagihan yang ditandai lunas manual.'),
      findsOneWidget,
    );
  });

  testWidgets('repayment chart scrolls with the debt list on a small screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'pengaturan_ukuran_teks': 'large'});
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Tagihan',
            'nama_orang': 'Budi',
            'jenis': 'hutang',
            'nominal': 100,
            'total_terbayar': 0,
            'tanggal': _tanggal(DateTime.now()),
          },
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    final grup = find.byKey(const ValueKey('grup-tagihan-budi-hutang'));
    await tester.ensureVisible(grup);
    await tester.pumpAndSettle();
    await tester.tap(grup);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('progres-pelunasan-orang')), findsOneWidget);
  });

  testWidgets('repayment chart labels are localized in English', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'pengaturan_bahasa': 'en'});
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    expect(find.text('Repayment progress'), findsOneWidget);
    expect(find.text('All groups and cycles'), findsOneWidget);
    expect(find.text('No bills to display.'), findsOneWidget);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const Key('grafik-pelunasan-sisa'))),
      ),
      'Rp 0',
    );
  });

  testWidgets('person list shows only fully settled groups independently', (
    tester,
  ) async {
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Lunas lama',
        'nama_orang': 'Budi',
        'nominal': 100,
        'jenis': 'piutang',
        'tanggal': '2020-01-01',
        'lunas': 1,
        'total_terbayar': 100,
      },
      {
        'id': 2,
        'judul': 'Belum lunas',
        'nama_orang': 'Budi',
        'nominal': 100,
        'jenis': 'piutang',
        'tanggal': '2020-01-02',
        'lunas': 0,
        'total_terbayar': 40,
      },
      {
        'id': 3,
        'judul': 'Lunas',
        'nama_orang': 'Ani',
        'nominal': 50,
        'jenis': 'piutang',
        'tanggal': '2020-01-01',
        'lunas': 1,
        'total_terbayar': 50,
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => transactions,
        muatAngsuran: () async => [
          {'id': 1, 'transaksi_id': 1, 'nominal': 100, 'tanggal': '2020-02-01'},
          {'id': 2, 'transaksi_id': 2, 'nominal': 40, 'tanggal': '2020-02-02'},
          {'id': 3, 'transaksi_id': 3, 'nominal': 50, 'tanggal': '2020-02-03'},
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-ani-piutang')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-piutang')),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('tagihan-belum-dibayar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    final pembayaran = find.byKey(const ValueKey('pembayaran-non-cicilan-2'));
    expect(pembayaran, findsOneWidget);
    expect(
      find.descendant(of: pembayaran, matching: find.text('Rp 40')),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-piutang')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('grup-tagihan-ani-piutang')),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-ani-piutang')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-piutang')),
      findsNothing,
    );
  });

  testWidgets('new debt cycle stays separate from the paid person history', (
    tester,
  ) async {
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Piutang lama',
        'nama_orang': 'Budi',
        'nominal': 100,
        'jenis': 'piutang',
        'tanggal': '2020-01-01',
        'lunas': 1,
        'total_terbayar': 100,
        'siklus_tagihan': 0,
      },
      {
        'id': 2,
        'judul': 'Piutang baru',
        'nama_orang': 'Budi',
        'nominal': 60,
        'jenis': 'piutang',
        'tanggal': '2020-02-01',
        'lunas': 0,
        'total_terbayar': 20,
        'siklus_tagihan': 1,
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => transactions,
        muatAngsuran: () async => [
          {'id': 1, 'transaksi_id': 1, 'nominal': 100, 'tanggal': '2020-01-02'},
          {'id': 2, 'transaksi_id': 2, 'nominal': 20, 'tanggal': '2020-02-02'},
        ],
        catatArusTagihan:
            ({
              required namaOrang,
              required jenis,
              required terima,
              required nominal,
              required tanggal,
              required keterangan,
              int? siklusTagihan,
              int pengaruhiSaldo = 0,
              int? rekeningId,
              String? buktiPembayaran,
            }) async {
              expect(siklusTagihan, 1);
              expect(terima, isTrue);
              transactions[1]['total_terbayar'] = 60;
              transactions[1]['lunas'] = 1;
            },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang-1')));
    await tester.pumpAndSettle();
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-0'))),
      ),
      'Rp 60',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-1'))),
      ),
      'Rp 20',
    );
    expect(find.text('Piutang lama'), findsNothing);
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('pembayaran-non-cicilan-2')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('pembayaran-non-cicilan-1')),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('terima-tagihan-budi')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('nominal-arus-tagihan')), '40');
    await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-piutang')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-piutang-1')),
      findsOneWidget,
    );
    expect(find.text('Piutang: Rp 100'), findsOneWidget);
    expect(find.text('Piutang: Rp 60'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang')));
    await tester.pumpAndSettle();
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-0'))),
      ),
      'Rp 100',
    );
    expect(
      find.byKey(const ValueKey('pembayaran-non-cicilan-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('pembayaran-non-cicilan-2')),
      findsNothing,
    );
  });

  testWidgets('adding from a settled person opens the new unpaid list', (
    tester,
  ) async {
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Lama',
        'nama_orang': 'Budi',
        'nominal': 100,
        'jenis': 'piutang',
        'tanggal': '2020-01-01',
        'lunas': 1,
        'total_terbayar': 100,
        'siklus_tagihan': 0,
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => transactions,
        catatArusTagihan:
            ({
              required namaOrang,
              required jenis,
              required terima,
              required nominal,
              required tanggal,
              required keterangan,
              int? siklusTagihan,
              int pengaruhiSaldo = 0,
              int? rekeningId,
              String? buktiPembayaran,
            }) async {
              expect(siklusTagihan, 0);
              expect(terima, isFalse);
              transactions.add({
                'id': 2,
                'judul': keterangan,
                'nama_orang': namaOrang,
                'nominal': nominal,
                'jenis': jenis,
                'tanggal': tanggal,
                'lunas': 0,
                'total_terbayar': 0,
                'siklus_tagihan': 1,
              });
            },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('memberi-tagihan-budi')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('keterangan-arus-tagihan')),
      'Baru',
    );
    await tester.enterText(find.byKey(const Key('nominal-arus-tagihan')), '60');
    await tester.tap(find.byKey(const Key('simpan-arus-tagihan')));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);
    expect(
      find.byKey(const ValueKey('detail-orang-budi-piutang')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-piutang-1')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-piutang')),
      findsOneWidget,
    );
  });

  testWidgets('deletes a recent non-installment payment as one event', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Pertama',
        'nama_orang': 'Budi',
        'nominal': 100,
        'jenis': 'piutang',
        'tanggal': '2020-01-01',
        'lunas': 1,
        'total_terbayar': 100,
      },
      {
        'id': 2,
        'judul': 'Kedua',
        'nama_orang': 'Budi',
        'nominal': 100,
        'jenis': 'piutang',
        'tanggal': '2020-01-02',
        'lunas': 0,
        'total_terbayar': 60,
      },
    ];
    final payments = <Map<String, dynamic>>[
      {
        'id': 1,
        'transaksi_id': 1,
        'nominal': 100,
        'tanggal': '2020-02-01',
        'dibuat_pada': now.toIso8601String(),
        'arus_pembayaran_id': 1,
      },
      {
        'id': 2,
        'transaksi_id': 2,
        'nominal': 50,
        'tanggal': '2020-02-01',
        'dibuat_pada': now.toIso8601String(),
        'arus_pembayaran_id': 1,
      },
      {
        'id': 3,
        'transaksi_id': 2,
        'nominal': 10,
        'tanggal': '2020-01-15',
        'dibuat_pada': now
            .subtract(const Duration(hours: 25))
            .toIso8601String(),
      },
    ];
    var calls = 0;
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => transactions,
        muatAngsuran: () async => payments,
        hapusPembayaranNonCicilan: ({required angsuranId}) async {
          expect(angsuranId, 1);
          calls++;
          payments.removeWhere((item) => item['arus_pembayaran_id'] == 1);
          transactions.first['lunas'] = 0;
          transactions.first['total_terbayar'] = 0;
          transactions.last['total_terbayar'] = 10;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    final combined = find.byKey(const ValueKey('pembayaran-non-cicilan-1'));
    expect(
      find.descendant(of: combined, matching: find.text('Rp 150')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('pembayaran-non-cicilan-2')),
      findsNothing,
    );
    final expired = find.byKey(
      const ValueKey('hapus-pembayaran-non-cicilan-3'),
    );
    expect(tester.widget<IconButton>(expired).onPressed, isNull);
    final delete = find.byKey(const ValueKey('hapus-pembayaran-non-cicilan-1'));
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('konfirmasi-hapus-pembayaran')));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(
      find.byKey(const ValueKey('pembayaran-non-cicilan-1')),
      findsNothing,
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
      ),
      'Rp 190',
    );
    expect(
      find.byKey(const ValueKey('pembayaran-non-cicilan-3')),
      findsOneWidget,
    );
  });

  testWidgets('scheduled partial payments remain in installment history', (
    tester,
  ) async {
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Piutang cicilan',
            'nama_orang': 'Budi',
            'nominal': 100,
            'jenis': 'piutang',
            'tanggal': '2020-01-01',
            'lunas': 0,
            'total_terbayar': 40,
          },
        ],
        muatAngsuran: () async => [
          {'id': 1, 'transaksi_id': 1, 'nominal': 40, 'tanggal': '2020-02-01'},
        ],
        muatJadwalAngsuran: () async => [
          {
            'id': 1,
            'transaksi_id': 1,
            'nomor': 1,
            'nominal': 40,
            'tanggal_jatuh_tempo': '2020-02-01',
            'angsuran_id': 1,
          },
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-piutang')),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('tagihan-belum-dibayar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('pembayaran-non-cicilan-1')),
      findsNothing,
    );
    final pembayaranCicilan = find.byKey(
      const ValueKey('pembayaran-cicilan-1'),
    );
    expect(pembayaranCicilan, findsOneWidget);
    expect(
      find.descendant(of: pembayaranCicilan, matching: find.text('Rp 40')),
      findsOneWidget,
    );
  });

  testWidgets('daily transaction detail confirms deletion and handles errors', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Jajan',
        'nominal': 960899,
        'jenis': 'pengeluaran',
        'rekening_id': 1,
        'kategori': 'Belanja',
        'tanggal': '2026-04-03',
        'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
      },
    ];
    final penghapusan = Completer<int>();
    var jumlahHapus = 0;
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transactions,
        hapusTransaksi: (id) async {
          expect(id, 1);
          jumlahHapus++;
          if (jumlahHapus == 1) return 0;
          final hasil = await penghapusan.future;
          transactions.removeWhere((item) => item['id'] == id);
          return hasil;
        },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('edit-transaksi-1')), findsNothing);
    expect(find.byKey(const ValueKey('hapus-transaksi-1')), findsNothing);
    await _bukaRiwayatJikaPerlu(tester, DateTime(2026, 4, 3));
    await tester.ensureVisible(
      find.byKey(const ValueKey('transaksi-harian-1')),
    );
    await tester.tap(find.byKey(const ValueKey('transaksi-harian-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('detail-transaksi-1')), findsOneWidget);
    expect(find.text('Detail Transaksi'), findsOneWidget);
    expect(find.text('- Rp 960.899'), findsOneWidget);
    expect(find.text('3 April 2026'), findsOneWidget);
    expect(find.text('Kas'), findsOneWidget);
    expect(find.text('Jajan'), findsOneWidget);
    expect(find.text('Belanja'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('hapus-transaksi-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(jumlahHapus, 0);

    await tester.tap(find.byKey(const ValueKey('hapus-transaksi-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('konfirmasi-hapus-transaksi')));
    await tester.pumpAndSettle();
    expect(jumlahHapus, 1);
    expect(find.text('Transaksi tidak ditemukan.'), findsOneWidget);
    expect(find.byKey(const ValueKey('detail-transaksi-1')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('hapus-transaksi-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('konfirmasi-hapus-transaksi')));
    await tester.pump();
    expect(jumlahHapus, 2);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('hapus-transaksi-1')))
          .onPressed,
      isNull,
    );
    penghapusan.complete(1);
    await tester.pumpAndSettle();
    expect(transactions, isEmpty);
    expect(find.byKey(const ValueKey('detail-transaksi-1')), findsNothing);
    expect(find.byKey(const ValueKey('transaksi-harian-1')), findsNothing);
  });

  testWidgets('daily income detail shows optional fields and timestamp', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'pengaturan_tema': 'dark',
      'pengaturan_ukuran_teks': 'large',
    });
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 2,
            'judul': 'Gaji',
            'nominal': 100000,
            'jenis': 'pemasukan',
            'tanggal': '2026-04-03T15:24:00',
          },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _bukaRiwayatJikaPerlu(tester, DateTime(2026, 4, 3));
    await tester.ensureVisible(
      find.byKey(const ValueKey('transaksi-harian-2')),
    );
    await tester.tap(find.byKey(const ValueKey('transaksi-harian-2')));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(320, 700);
    await tester.pumpAndSettle();
    expect(find.text('+ Rp 100.000'), findsOneWidget);
    expect(find.text('3 April 2026 · 15:24'), findsOneWidget);
    expect(find.text('Tanpa kategori'), findsOneWidget);
    expect(find.text('Tidak diketahui'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('converted debt is managed from the debt tab', (
    WidgetTester tester,
  ) async {
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Pinjaman',
        'nominal': 1000,
        'jenis': 'pemasukan',
        'rekening_id': 1,
        'tanggal': _tanggal(DateTime.now()),
        'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transactions,
        ubahTransaksi: (id, changes) async {
          transactions[0] = {...transactions[0], ...changes};
          return 1;
        },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('transaksi-harian-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('edit-transaksi-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('jenis-transaksi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang (Kita Pinjam)').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('nama-orang-transaksi')),
      'Dina',
    );
    await tester.ensureVisible(
      find.byKey(const Key('simpan-perubahan-transaksi')),
    );
    await tester.tap(find.byKey(const Key('simpan-perubahan-transaksi')));
    await tester.pumpAndSettle();
    expect(transactions.single['jenis'], 'hutang');
    expect(find.text('Dina'), findsOneWidget);
    expect(find.byKey(const ValueKey('edit-transaksi-1')), findsNothing);
    expect(find.byKey(const ValueKey('hapus-transaksi-1')), findsNothing);
    expect(
      find.text('Untuk mengelola hutang atau piutang, buka tab Hutang.'),
      findsOneWidget,
    );
  });

  testWidgets('allows editing a transaction only during its first 24 hours', (
    WidgetTester tester,
  ) async {
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Belanja',
        'nominal': 1000,
        'jenis': 'pengeluaran',
        'kategori': 'Dapur',
        'tanggal': _tanggal(DateTime.now()),
        'dibuat_pada': DateTime.now()
            .toUtc()
            .subtract(const Duration(hours: 1))
            .toIso8601String(),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 2,
        'judul': 'Transaksi lama',
        'nominal': 2000,
        'jenis': 'pengeluaran',
        'kategori': null,
        'tanggal': _tanggal(DateTime.now()),
        'dibuat_pada': DateTime.now()
            .toUtc()
            .subtract(const Duration(hours: 25))
            .toIso8601String(),
        'lunas': 0,
        'total_terbayar': 0,
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transactions,
        ubahTransaksi: (id, perubahan) async {
          expect(id, 1);
          transactions[0] = {...transactions[0], ...perubahan};
          return 1;
        },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('edit-transaksi-1')), findsNothing);
    expect(find.byKey(const ValueKey('hapus-transaksi-1')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('transaksi-harian-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('edit-transaksi-2')), findsNothing);
    expect(find.byKey(const ValueKey('hapus-transaksi-2')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('transaksi-harian-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('edit-transaksi-1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('edit-transaksi-1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('judul-transaksi')),
      'Belanja diperbarui',
    );
    await tester.ensureVisible(
      find.byKey(const Key('simpan-perubahan-transaksi')),
    );
    await tester.tap(find.byKey(const Key('simpan-perubahan-transaksi')));
    await tester.pumpAndSettle();

    expect(transactions[0]['judul'], 'Belanja diperbarui');
    expect(find.textContaining('Belanja diperbarui'), findsOneWidget);
  });

  test('only unpaid debts are editable regardless of age', () {
    final old = DateTime.now()
        .toUtc()
        .subtract(const Duration(days: 3))
        .toIso8601String();
    final item = <String, Object?>{
      'jenis': 'hutang',
      'nominal': 100,
      'total_terbayar': 40,
      'dibuat_pada': old,
      'lunas': 0,
      'ditandai_lunas': 0,
    };
    expect(transaksiDapatDiubah(item), isTrue);
    expect(transaksiDapatDiubah({...item, 'jenis': 'piutang'}), isTrue);
    expect(transaksiDapatDiubah({...item, 'lunas': 1}), isFalse);
    expect(transaksiDapatDiubah({...item, 'ditandai_lunas': 1}), isFalse);
    expect(transaksiDapatDiubah({...item, 'total_terbayar': 100}), isFalse);
    expect(transaksiDapatDiubah({...item, 'jenis': 'pengeluaran'}), isFalse);
  });

  testWidgets('edits old unpaid debts without changing paid installments', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final old = DateTime.now()
        .toUtc()
        .subtract(const Duration(days: 3))
        .toIso8601String();
    final transaksi = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Hutang lama',
        'nama_orang': 'Dina',
        'nominal': 100,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'dibuat_pada': old,
        'lunas': 0,
        'total_terbayar': 40,
      },
      {
        'id': 2,
        'judul': 'Piutang lama',
        'nama_orang': 'Dina',
        'nominal': 80,
        'jenis': 'piutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 3,
        'judul': 'Sudah lunas',
        'nama_orang': 'Dina',
        'nominal': 100,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
        'lunas': 1,
        'total_terbayar': 100,
      },
      {
        'id': 4,
        'judul': 'Ditandai lunas',
        'nama_orang': 'Dina',
        'nominal': 100,
        'jenis': 'piutang',
        'tanggal': _tanggal(DateTime.now()),
        'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
        'lunas': 0,
        'ditandai_lunas': 1,
        'total_terbayar': 0,
      },
    ];
    var jumlahUbah = 0;
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transaksi,
        ubahTransaksi: (id, perubahan) async {
          jumlahUbah++;
          final index = transaksi.indexWhere((item) => item['id'] == id);
          transaksi[index] = {...transaksi[index], ...perubahan};
          return 1;
        },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-dina-hutang')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('edit-transaksi-1')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('hutang-piutang-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('jenis-transaksi')), findsNothing);
    await tester.enterText(find.byKey(const Key('nominal-transaksi')), '39');
    await tester.ensureVisible(
      find.byKey(const Key('simpan-perubahan-transaksi')),
    );
    await tester.tap(find.byKey(const Key('simpan-perubahan-transaksi')));
    await tester.pumpAndSettle();
    expect(jumlahUbah, 0);
    expect(
      find.text(
        'Nominal tidak boleh kurang dari total cicilan yang sudah dibayar.',
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('nominal-transaksi')), '140');
    await tester.enterText(
      find.byKey(const Key('judul-transaksi')),
      'Hutang baru',
    );
    await tester.ensureVisible(
      find.byKey(const Key('pengaruhi-saldo-tagihan')),
    );
    await tester.tap(find.byKey(const Key('pengaruhi-saldo-tagihan')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('simpan-perubahan-transaksi')),
    );
    await tester.tap(find.byKey(const Key('simpan-perubahan-transaksi')));
    await tester.pumpAndSettle();
    expect(transaksi.first['nominal'], 140);
    expect(transaksi.first['total_terbayar'], 40);
    expect(transaksi.first['pengaruhi_saldo'], 1);
    expect(transaksi.first['rekening_id'], 1);
    expect(find.text('Hutang baru'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(find.text('Sudah lunas'), findsOneWidget);
    expect(find.text('Ditandai lunas'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-dina-hutang')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-dina-hutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(find.text('Sudah lunas'), findsOneWidget);
    expect(find.text('Ditandai lunas'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-belum-dibayar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-dina-piutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('hutang-piutang-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('jenis-transaksi')), findsNothing);
    await tester.ensureVisible(
      find.byKey(const Key('simpan-perubahan-transaksi')),
    );
    await tester.tap(find.byKey(const Key('simpan-perubahan-transaksi')));
    await tester.pumpAndSettle();
    expect(transaksi[1]['jenis'], 'piutang');

    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('hutang-piutang-4')), findsOneWidget);
    expect(find.text('Sudah lunas'), findsNothing);
  });

  for (final jenis in ['hutang', 'piutang']) {
    testWidgets('deletes an unpaid $jenis from its edit form', (
      WidgetTester tester,
    ) async {
      final transaksi = <Map<String, dynamic>>[
        {
          'id': 1,
          'judul': 'Tagihan belum dibayar',
          'nama_orang': 'Dina',
          'nominal': 100,
          'jenis': jenis,
          'tanggal': _tanggal(DateTime.now()),
          'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
          'lunas': 0,
          'ditandai_lunas': 0,
          'total_terbayar': 0,
        },
      ];
      var jumlahHapus = 0;
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => transaksi,
          hapusTransaksi: (id) async {
            expect(id, 1);
            jumlahHapus++;
            transaksi.removeWhere((item) => item['id'] == id);
            return 1;
          },
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hutang'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('grup-tagihan-dina-$jenis')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hutang-piutang-1')));
      await tester.pumpAndSettle();

      final hapus = find.byKey(const Key('hapus-tagihan-dari-form-ubah'));
      expect(hapus, findsOneWidget);
      await tester.ensureVisible(hapus);
      await tester.tap(hapus);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(jumlahHapus, 0);
      expect(
        find.byKey(const Key('simpan-perubahan-transaksi')),
        findsOneWidget,
      );

      await tester.tap(hapus);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('konfirmasi-hapus-tagihan')));
      await tester.pumpAndSettle();
      expect(jumlahHapus, 1);
      expect(transaksi, isEmpty);
      expect(find.byKey(const Key('simpan-perubahan-transaksi')), findsNothing);
    });
  }

  testWidgets('backs up and restores data through Google Drive controls', (
    WidgetTester tester,
  ) async {
    final layananCadangan = _LayananCadanganGooglePalsu();
    var jumlahPemuatan = 0;
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async {
          jumlahPemuatan++;
          return [];
        },
        layananCadanganGoogle: layananCadangan,
        keamanan: _keamananPalsu(),
        layananAkunPengguna: _LayananAkunPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-data-pengguna')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu-backup-google')),
      100,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('daftar-data-pengguna')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-backup-google')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();
    expect(find.text('pemilik@example.com'), findsOneWidget);

    await tester.tap(find.byKey(const Key('backup-google')));
    await tester.pumpAndSettle();
    expect(layananCadangan.jumlahBackup, 1);
    expect(find.textContaining('Backup terakhir:'), findsOneWidget);

    await tester.tap(find.byKey(const Key('restore-google')));
    await tester.pumpAndSettle();
    expect(find.text('Pulihkan backup?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-restore-google')));
    await tester.pumpAndSettle();

    expect(layananCadangan.jumlahPemulihan, 1);
    expect(jumlahPemuatan, 2);
  });

  testWidgets('auto-backup switch persists per account and shows local time', (
    tester,
  ) async {
    await initializeDateFormatting();
    SharedPreferences.setMockInitialValues({
      'waktu_auto_backup_uid-pemilik': '2026-11-13T04:30:00.000Z',
    });
    final drive = _LayananCadanganGooglePalsu();
    final akun = _LayananAkunPalsu();
    await drive.masuk();
    Widget halaman() => MaterialApp(
      locale: const Locale('en'),
      home: HalamanCadanganGoogle(
        layananGoogle: drive,
        layananAkun: akun,
        profil: akun.profil!,
        muatUlangData: () async {},
      ),
    );

    await tester.pumpWidget(halaman());
    await tester.pumpAndSettle();
    expect(find.text('Auto-backup'), findsOneWidget);
    final waktu = DateTime.parse('2026-11-13T04:30:00.000Z').toLocal();
    expect(
      find.text(
        'Last automatic backup: ${DateFormat('dd MMM yyyy, HH:mm', 'en').format(waktu)}',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('auto-backup-switch')))
          .value,
      isTrue,
    );
    await tester.tap(find.byKey(const Key('auto-backup-switch')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('auto-backup-switch')))
          .value,
      isFalse,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(halaman());
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('auto-backup-switch')))
          .value,
      isFalse,
    );
  });

  testWidgets('auto-backup time updates while the backup screen is open', (
    tester,
  ) async {
    await initializeDateFormatting();
    final drive = _LayananCadanganGooglePalsu();
    final akun = _LayananAkunPalsu();
    await drive.masuk();
    final autoBackup = LayananAutoBackup(
      drive: drive,
      akun: akun,
      debounce: const Duration(milliseconds: 10),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanCadanganGoogle(
          layananGoogle: drive,
          layananAkun: akun,
          profil: akun.profil!,
          muatUlangData: () async {},
          layananAutoBackup: autoBackup,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No automatic backup yet.'), findsOneWidget);
    autoBackup.jadwalkanAutoBackup();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();
    expect(drive.jumlahBackup, 1);
    expect(find.textContaining('Last automatic backup:'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    autoBackup.dispose();
  });

  testWidgets('older data loads cannot replace the latest refresh', (
    tester,
  ) async {
    final muatanLama = Completer<List<Map<String, dynamic>>>();
    var jumlahMuat = 0;
    Map<String, dynamic> transaksi(int id) => {
      'id': id,
      'judul': 'Catatan $id',
      'nominal': 100,
      'jenis': 'pengeluaran',
      'tanggal': _tanggal(DateTime.now()),
    };
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () {
          jumlahMuat++;
          return jumlahMuat == 1
              ? muatanLama.future
              : Future.value([transaksi(2)]);
        },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    muatanLama.complete([transaksi(1)]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arus Kas'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('transaksi-harian-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('transaksi-harian-1')), findsNothing);
  });

  testWidgets('sets a PIN and locks the app when it resumes', (
    WidgetTester tester,
  ) async {
    final penyimpanan = _PenyimpananAmanPalsu();
    final keamanan = AppSecurityService(
      penyimpanan: penyimpanan,
      iterations: 100,
      penghitungHashPin: _hashPinPalsu,
    );
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: keamanan,
        layananAkunPengguna: _LayananAkunPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-data-pengguna')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu-pengaturan-keamanan')),
      100,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('daftar-data-pengguna')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengaturan-keamanan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('atur-pin')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('pin-setting-input')),
      '123456',
    );
    await tester.enterText(
      find.byKey(const Key('pin-confirm-input')),
      '123456',
    );
    await tester.tap(find.byKey(const Key('simpan-pin')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(await keamanan.pinTersimpan, isTrue);
    expect(await keamanan.verifikasiPin('123456'), isTrue);
    final storedValue = penyimpanan.nilai('kunci_aplikasi_pin_v1');
    expect(storedValue, isNot('123456'));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Aplikasi terkunci'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('pin-login')), '123456');
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('buka-dengan-pin')))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.byKey(const Key('buka-dengan-pin')));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard Laporan'), findsOneWidget);
  });

  testWidgets('changes app language, font, and theme from user settings', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengaturan-tampilan')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('pilih-bahasa')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(find.text('Display and language settings'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
      const Locale('en'),
    );

    await tester.tap(find.byKey(const Key('pilih-ukuran-teks')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Large').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pilih-jenis-huruf')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Serif').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pilih-tema')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    final settingsContext = tester.element(
      find.text('Display and language settings'),
    );
    expect(Theme.of(settingsContext).textTheme.bodyMedium?.fontFamily, 'serif');
    expect(MediaQuery.textScalerOf(settingsContext).scale(14), greaterThan(14));
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('pengaturan_bahasa'), 'en');
    expect(preferences.getString('pengaturan_tema'), 'dark');
    expect(preferences.getString('pengaturan_ukuran_teks'), 'large');
    expect(preferences.getString('pengaturan_jenis_huruf'), 'serif');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Reports dashboard'), findsOneWidget);
  });

  testWidgets('new fonts can be selected and persist after restarting', (
    tester,
  ) async {
    for (final pilihan in [
      (label: 'Lato', nilai: 'lato', family: 'Lato'),
      (
        label: 'Roboto Condensed',
        nilai: 'roboto-condensed',
        family: 'RobotoCondensed',
      ),
    ]) {
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => [],
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu-pengguna')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu-pengaturan-tampilan')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pilih-jenis-huruf')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pilihan.label).last);
      await tester.pumpAndSettle();
      var app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme!.textTheme.bodyMedium!.fontFamily, pilihan.family);
      expect(app.darkTheme!.textTheme.bodyMedium!.fontFamily, pilihan.family);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getString('pengaturan_jenis_huruf'), pilihan.nilai);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => [],
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme!.textTheme.bodyMedium!.fontFamily, pilihan.family);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('bundled font families render distinct text', (tester) async {
    final lato = FontLoader('Lato')
      ..addFont(rootBundle.load('assets/fonts/Lato/Lato-Regular.ttf'));
    final roboto = FontLoader('RobotoCondensed')
      ..addFont(
        rootBundle.load(
          'assets/fonts/RobotoCondensed/RobotoCondensed-Regular.ttf',
        ),
      );
    await lato.load();
    await roboto.load();

    double lebarTeks(String family) {
      final painter = TextPainter(
        text: TextSpan(
          text: 'Keuangan Pribadi 12345',
          style: TextStyle(fontFamily: family, fontSize: 24),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      final lebar = painter.width;
      painter.dispose();
      return lebar;
    }

    expect(
      (lebarTeks('Lato') - lebarTeks('RobotoCondensed')).abs(),
      greaterThan(1),
    );
  });

  testWidgets('opens locally without using a linked Google account', (
    WidgetTester tester,
  ) async {
    final keamanan = _keamananPalsu();
    await keamanan.izinkanAkunGoogle('pemilik@example.com');
    final google = _LayananCadanganGooglePalsu();
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        layananCadanganGoogle: google,
        keamanan: keamanan,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Laporan'), findsOneWidget);
    expect(google.jumlahMuatAkun, 0);
    expect(google.jumlahMasuk, 0);
  });

  testWidgets('requires a Google profile for PIN and backup settings', (
    WidgetTester tester,
  ) async {
    final keamanan = _keamananPalsu();
    final google = _LayananCadanganGooglePalsu();
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        layananCadanganGoogle: google,
        keamanan: keamanan,
        layananAkunPengguna: _LayananAkunPalsu(masuk: false),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-data-pengguna')));
    await tester.pumpAndSettle();
    final security = tester.widget<ListTile>(
      find.byKey(const Key('menu-pengaturan-keamanan')),
    );
    final backup = tester.widget<ListTile>(
      find.byKey(const Key('menu-backup-google')),
    );
    expect(security.onTap, isNull);
    expect(backup.onTap, isNull);
    await tester.tap(find.byKey(const Key('login-akun-google')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu-pengaturan-keamanan')),
      100,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('daftar-data-pengguna')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengaturan-keamanan')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('atur-pin')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu-backup-google')),
      100,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('daftar-data-pengguna')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-backup-google')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();
    expect(find.text('pemilik@example.com'), findsOneWidget);
  });

  testWidgets('rejects a different Drive account before accessing backups', (
    tester,
  ) async {
    final google = _LayananCadanganGooglePalsu(email: 'lain@example.com');
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
        layananAkunPengguna: _LayananAkunPalsu(),
        layananCadanganGoogle: google,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-data-pengguna')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu-backup-google')),
      100,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('daftar-data-pengguna')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-backup-google')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Akun Drive harus sama'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('backup-google')))
          .onPressed,
      isNull,
    );
    expect(google.jumlahMuatWaktu, 0);
    expect(google.jumlahBackup, 0);
    expect(google.jumlahPemulihan, 0);
  });

  testWidgets('PIN cannot be changed if the profile session changes', (
    tester,
  ) async {
    final akun = _LayananAkunPalsu();
    final keamanan = _keamananPalsu();
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: keamanan,
        layananAkunPengguna: akun,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-data-pengguna')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu-pengaturan-keamanan')),
      100,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('daftar-data-pengguna')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengaturan-keamanan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('atur-pin')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('pin-setting-input')),
      '123456',
    );
    await tester.enterText(
      find.byKey(const Key('pin-confirm-input')),
      '123456',
    );
    akun.profil = null;
    await tester.tap(find.byKey(const Key('simpan-pin')));
    await tester.pumpAndSettle();
    expect(await keamanan.pinTersimpan, isFalse);
    expect(find.textContaining('Masuk kembali'), findsOneWidget);
  });

  testWidgets('a different recovery account cannot remain on a new PIN', (
    tester,
  ) async {
    final keamanan = _keamananPalsu();
    await keamanan.simpanAkunPemulihan(
      uid: 'old-uid',
      email: 'lama@example.com',
    );
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: keamanan,
        layananAkunPengguna: _LayananAkunPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-data-pengguna')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu-pengaturan-keamanan')),
      100,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('daftar-data-pengguna')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengaturan-keamanan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('atur-pin')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Akun pemulihan berbeda'), findsOneWidget);
    expect(find.byKey(const Key('pin-setting-input')), findsNothing);
    expect(await keamanan.pinTersimpan, isFalse);
  });

  testWidgets('rechecks profile and Drive identity before writing backup', (
    tester,
  ) async {
    final akun = _LayananAkunPalsu();
    final drive = _LayananCadanganGooglePalsu();
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: _keamananPalsu(),
        layananAkunPengguna: akun,
        layananCadanganGoogle: drive,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-pengguna')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-data-pengguna')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu-backup-google')),
      100,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('daftar-data-pengguna')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-backup-google')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();
    akun.profil = null;
    await tester.tap(find.byKey(const Key('backup-google')));
    await tester.pumpAndSettle();
    expect(drive.jumlahBackup, 0);
    await akun.masukDenganGoogle();
    drive.email = 'lain@example.com';
    await tester.tap(find.byKey(const Key('backup-google')));
    await tester.pumpAndSettle();
    expect(drive.jumlahBackup, 0);
    expect(find.textContaining('Akun Drive harus sama'), findsOneWidget);
  });

  testWidgets('does not read backup while the profile changes during loading', (
    tester,
  ) async {
    final akun = _LayananAkunPalsu();
    final drive = _LayananCadanganGooglePalsu();
    await drive.masuk();
    drive.tungguMuatAkun = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanCadanganGoogle(
          layananGoogle: drive,
          layananAkun: akun,
          profil: akun.profil!,
          muatUlangData: () async {},
        ),
      ),
    );
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('login-google')))
          .onPressed,
      isNull,
    );
    akun.profil = null;
    drive.tungguMuatAkun!.complete();
    await tester.pumpAndSettle();
    expect(drive.jumlahMuatWaktu, 0);
    expect(find.textContaining('Masuk kembali'), findsOneWidget);
  });

  testWidgets('an existing PIN still unlocks without a Google profile', (
    tester,
  ) async {
    final keamanan = _keamananPalsu();
    await keamanan.aturPin('123456');
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [],
        keamanan: keamanan,
        layananAkunPengguna: _LayananAkunPalsu(masuk: false),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pin-login')), '123456');
    await tester.pump();
    await tester.tap(find.byKey(const Key('buka-dengan-pin')));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard Laporan'), findsOneWidget);
    expect(await keamanan.verifikasiPin('123456'), isTrue);
  });

  testWidgets('reports cash flow and remaining debt balances', (
    WidgetTester tester,
  ) async {
    final sekarang = DateTime.now();
    final tanggalBulanIni = DateTime(
      sekarang.year,
      sekarang.month,
      sekarang.day,
    );
    final tanggalBulanLalu = DateTime(sekarang.year, sekarang.month - 1, 25);
    final tanggalBulanDepan = DateTime(sekarang.year, sekarang.month + 1, 2);
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Gaji',
            'nominal': 1000,
            'jenis': 'pemasukan',
            'rekening_id': 1,
            'tanggal': _tanggal(tanggalBulanIni),
            'lunas': 0,
            'total_terbayar': 0,
          },
          {
            'id': 2,
            'judul': 'Belanja',
            'nominal': 400,
            'jenis': 'pengeluaran',
            'rekening_id': 1,
            'kategori': 'Belanja',
            'tanggal': _tanggal(tanggalBulanIni),
            'lunas': 0,
            'total_terbayar': 0,
          },
          {
            'id': 3,
            'judul': 'Hutang A',
            'nominal': 100,
            'jenis': 'hutang',
            'tanggal': _tanggalLama(tanggalBulanLalu),
            'lunas': 0,
            'total_terbayar': 35,
          },
          {
            'id': 4,
            'judul': 'Piutang B',
            'nominal': 200,
            'jenis': 'piutang',
            'tanggal': _tanggal(tanggalBulanIni),
            'lunas': 0,
            'total_terbayar': 50,
          },
          {
            'id': 5,
            'judul': 'Pemasukan Bulan Lalu',
            'nominal': 999,
            'jenis': 'pemasukan',
            'tanggal': _tanggalLama(tanggalBulanLalu),
            'lunas': 0,
            'total_terbayar': 0,
          },
        ],
        muatAngsuran: () async => [
          {
            'transaksi_id': 3,
            'nominal': 10,
            'tanggal': _tanggal(tanggalBulanLalu),
          },
          {
            'transaksi_id': 3,
            'nominal': 20,
            'tanggal': _tanggal(tanggalBulanIni),
          },
          {
            'transaksi_id': 3,
            'nominal': 5,
            'tanggal': _tanggal(tanggalBulanDepan),
          },
          {
            'transaksi_id': 4,
            'nominal': 50,
            'tanggal': _tanggal(tanggalBulanIni),
          },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    expect(find.text('Rp 600'), findsOneWidget);
    expect(find.text('Rp 70'), findsOneWidget);
    expect(find.text('Rp 150'), findsOneWidget);
    expect(find.text('Rp 999'), findsNothing);
    expect(find.text('Pengeluaran Terbesar'), findsOneWidget);
    expect(find.text('Semua Transaksi (2)'), findsNothing);
    expect(find.text('Rincian Pemasukan (1)'), findsNothing);
    expect(find.text('Rincian Pengeluaran (1)'), findsNothing);
    expect(find.text('Gaji'), findsNothing);
    expect(find.text('Belanja'), findsNothing);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('nominal-grafik-Pemasukan'))),
      ),
      'Rp 1.000',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('nominal-grafik-Pengeluaran'))),
      ),
      'Rp 400',
    );

    final dropdownPemasukan = find.byKey(
      const ValueKey('daftar-transaksi-pemasukan-periode'),
    );
    await tester.ensureVisible(dropdownPemasukan);
    await tester.tap(dropdownPemasukan);
    await tester.pumpAndSettle();
    expect(find.text('Gaji'), findsNothing);
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(
            const ValueKey(
              'nilai-persentase-kategori-pemasukan-Tanpa kategori',
            ),
          ),
        ),
      ),
      '100%',
    );
    final barisPemasukan = find.byKey(
      const ValueKey('kategori-pemasukan-periode-Tanpa kategori'),
    );
    expect(
      find.descendant(
        of: barisPemasukan,
        matching: find.textContaining('PEMASUKAN'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: barisPemasukan,
        matching: find.textContaining('Rekening:'),
      ),
      findsNothing,
    );
    final dropdownPengeluaran = find.byKey(
      const ValueKey('daftar-transaksi-pengeluaran-periode'),
    );
    await tester.ensureVisible(dropdownPengeluaran);
    await tester.tap(dropdownPengeluaran);
    await tester.pumpAndSettle();
    expect(find.text('Belanja'), findsOneWidget);
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(
            const ValueKey('nilai-persentase-kategori-pengeluaran-Belanja'),
          ),
        ),
      ),
      '100%',
    );
    final barisPengeluaran = find.byKey(
      const ValueKey('kategori-pengeluaran-periode-Belanja'),
    );
    expect(
      find.descendant(
        of: barisPengeluaran,
        matching: find.textContaining('PENGELUARAN'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: barisPengeluaran,
        matching: find.textContaining('Rekening:'),
      ),
      findsNothing,
    );
    expect(tester.widget<ListTile>(barisPengeluaran).subtitle, isNull);

    await tester.ensureVisible(find.text('Realtime'));
    await tester.tap(find.text('Realtime'));
    await tester.pumpAndSettle();
    final tanggalSekarang = DateTime.now();
    final locale = Localizations.localeOf(
      tester.element(find.byKey(const Key('pemilih-mode-periode'))),
    ).languageCode;
    final formatTanggalPeriode = DateFormat('dd MMM yyyy', locale);
    expect(
      find.text(
        '${formatTanggalPeriode.format(DateTime(tanggalSekarang.year, tanggalSekarang.month))} - '
        '${formatTanggalPeriode.format(DateTime(tanggalSekarang.year, tanggalSekarang.month + 1, 0))}',
      ),
      findsOneWidget,
    );
    expect(find.text('Pemasukan Bulan Lalu'), findsNothing);
    expect(find.text('Hutang A'), findsNothing);
    expect(find.text('Piutang B'), findsNothing);
    expect(find.text('Gaji'), findsNothing);
    expect(find.text('Sisa saldo'), findsNWidgets(2));
    expect(find.text('Belanja'), findsNWidgets(2));
  });

  testWidgets('groups custom dashboard cash flows by category', (
    WidgetTester tester,
  ) async {
    final tanggal = _tanggal(DateTime.now());
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Gaji',
            'nominal': 1000,
            'jenis': 'pemasukan',
            'kategori': 'Pekerjaan',
            'tanggal': tanggal,
            'lunas': 0,
            'total_terbayar': 0,
          },
          {
            'id': 2,
            'judul': 'Gaji',
            'nominal': 2000,
            'jenis': 'pemasukan',
            'kategori': 'Pekerjaan',
            'tanggal': tanggal,
            'lunas': 0,
            'total_terbayar': 0,
          },
          {
            'id': 3,
            'judul': 'Freelance',
            'nominal': 500,
            'jenis': 'pemasukan',
            'kategori': 'Pekerjaan',
            'tanggal': tanggal,
            'lunas': 0,
            'total_terbayar': 0,
          },
          {
            'id': 4,
            'judul': 'Belanja bulanan',
            'nominal': 200,
            'jenis': 'pengeluaran',
            'kategori': 'Dapur',
            'tanggal': tanggal,
            'lunas': 0,
            'total_terbayar': 0,
          },
          {
            'id': 5,
            'judul': 'Belanja bulanan',
            'nominal': 300,
            'jenis': 'pengeluaran',
            'kategori': 'Rumah',
            'tanggal': tanggal,
            'lunas': 0,
            'total_terbayar': 0,
          },
          {
            'id': 6,
            'judul': 'Gas',
            'nominal': 50,
            'jenis': 'pengeluaran',
            'kategori': 'Dapur',
            'tanggal': tanggal,
            'lunas': 0,
            'total_terbayar': 0,
          },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    expect(find.text('Semua Transaksi'), findsNothing);
    expect(
      find.byKey(const ValueKey('daftar-transaksi-pemasukan-periode')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('daftar-transaksi-pengeluaran-periode')),
      findsOneWidget,
    );
    final dropdownPemasukan = find.byKey(
      const ValueKey('daftar-transaksi-pemasukan-periode'),
    );
    await tester.ensureVisible(dropdownPemasukan);
    await tester.tap(dropdownPemasukan);
    await tester.pumpAndSettle();
    final pekerjaan = find.byKey(
      const ValueKey('kategori-pemasukan-periode-Pekerjaan'),
    );
    expect(pekerjaan, findsOneWidget);
    expect(
      find.descendant(of: pekerjaan, matching: find.text('Rp 3.500')),
      findsOneWidget,
    );
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(
            const ValueKey('nilai-persentase-kategori-pemasukan-Pekerjaan'),
          ),
        ),
      ),
      '100%',
    );
    expect(find.text('Gaji'), findsNothing);
    expect(find.text('Freelance'), findsNothing);
    final dropdownPengeluaran = find.byKey(
      const ValueKey('daftar-transaksi-pengeluaran-periode'),
    );
    await tester.ensureVisible(dropdownPengeluaran);
    await tester.tap(dropdownPengeluaran);
    await tester.pumpAndSettle();
    final dapur = find.byKey(
      const ValueKey('kategori-pengeluaran-periode-Dapur'),
    );
    expect(
      find.descendant(of: dapur, matching: find.text('Rp 250')),
      findsOneWidget,
    );
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(
            const ValueKey('nilai-persentase-kategori-pengeluaran-Dapur'),
          ),
        ),
      ),
      '${NumberFormat('0.#', 'id_ID').format(250 / 550 * 100)}%',
    );
    final dropdownPengeluaranTerbesar = find.byKey(
      const ValueKey('pengeluaran-terbesar-dropdown'),
    );
    await tester.ensureVisible(dropdownPengeluaranTerbesar);
    await tester.tap(dropdownPengeluaranTerbesar);
    await tester.pumpAndSettle();

    expect(find.text('Rincian Pemasukan (2)'), findsNothing);
    expect(find.text('Rincian Pengeluaran (2)'), findsNothing);
    expect(find.text('Berdasarkan Keterangan'), findsNothing);
    expect(find.text('Belanja bulanan'), findsNothing);
    expect(find.text('Gas'), findsNothing);
    expect(
      find.byKey(const ValueKey('pengeluaran-terbesar-kategori-Dapur')),
      findsOneWidget,
    );
    for (final kunci in [
      'pengeluaran-terbesar-kategori-Dapur',
      'pengeluaran-terbesar-kategori-Rumah',
    ]) {
      expect(
        tester.widget<ListTile>(find.byKey(ValueKey(kunci))).subtitle,
        isNull,
      );
    }
    final judulKategori = tester.widget(find.text('Berdasarkan Kategori'));
    expect(_bacaGayaText(judulKategori)?.fontWeight, FontWeight.bold);
    final persentaseDapur = find.byKey(
      const ValueKey('persentase-pengeluaran-kategori-Dapur'),
    );
    final persentaseRumah = find.byKey(
      const ValueKey('persentase-pengeluaran-kategori-Rumah'),
    );
    expect(persentaseDapur, findsOneWidget);
    expect(persentaseRumah, findsOneWidget);
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(
            const ValueKey('nilai-persentase-pengeluaran-kategori-Dapur'),
          ),
        ),
      ),
      '${NumberFormat('0.#', 'id_ID').format(250 / 550 * 100)}%',
    );
    expect(
      _bacaDataText(
        tester.widget(
          find.byKey(
            const ValueKey('nilai-persentase-pengeluaran-kategori-Rumah'),
          ),
        ),
      ),
      '${NumberFormat('0.#', 'id_ID').format(300 / 550 * 100)}%',
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pengeluaran-terbesar-kategori-Dapur')),
        matching: find.text('Rp 250'),
      ),
      findsOneWidget,
    );
    for (final baris in [
      pekerjaan,
      dapur,
      find.byKey(const ValueKey('pengeluaran-terbesar-kategori-Dapur')),
    ]) {
      final tile = tester.widget<ListTile>(baris);
      expect(tile.dense, isTrue);
      expect(tile.visualDensity, VisualDensity.compact);
      expect(_bacaGayaText(tile.title!)?.fontSize, 12);
      expect(_bacaGayaText(tile.trailing!)?.fontSize, 12);
    }
    expect(
      tester
          .getTopLeft(
            find.byKey(const ValueKey('pengeluaran-terbesar-kategori-Rumah')),
          )
          .dy,
      lessThan(
        tester
            .getTopLeft(
              find.byKey(const ValueKey('pengeluaran-terbesar-kategori-Dapur')),
            )
            .dy,
      ),
    );
  });

  testWidgets('truncates long categories in custom dropdowns', (
    WidgetTester tester,
  ) async {
    const keterangan =
        'Keterangan transaksi yang sangat panjang agar tetap satu baris';
    const kategori =
        'Kategori transaksi dengan keterangan panjang yang harus disingkat';
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': keterangan,
            'nominal': 50000,
            'jenis': 'pengeluaran',
            'kategori': kategori,
            'tanggal': _tanggal(DateTime.now()),
          },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    final dropdownPengeluaran = find.byKey(
      const ValueKey('daftar-transaksi-pengeluaran-periode'),
    );
    await tester.ensureVisible(dropdownPengeluaran);
    await tester.tap(dropdownPengeluaran);
    await tester.pumpAndSettle();

    final baris = find.byKey(
      ValueKey('kategori-pengeluaran-periode-$kategori'),
    );
    final judul = find.descendant(of: baris, matching: find.text(kategori));
    expect(
      find.descendant(of: baris, matching: find.text(keterangan)),
      findsNothing,
    );
    expect(_bacaMaxLines(tester.widget(judul)), 1);
    expect(_bacaOverflow(tester.widget(judul)), TextOverflow.ellipsis);

    final dropdownPengeluaranTerbesar = find.byKey(
      const ValueKey('pengeluaran-terbesar-dropdown'),
    );
    await tester.ensureVisible(dropdownPengeluaranTerbesar);
    await tester.tap(dropdownPengeluaranTerbesar);
    await tester.pumpAndSettle();

    final judulPengeluaranTerbesar = find.descendant(
      of: find.byKey(ValueKey('pengeluaran-terbesar-kategori-$kategori')),
      matching: find.text(kategori),
    );
    expect(_bacaMaxLines(tester.widget(judulPengeluaranTerbesar)), 1);
    expect(
      _bacaOverflow(tester.widget(judulPengeluaranTerbesar)),
      TextOverflow.ellipsis,
    );
  });

  testWidgets('creates and pays a monthly installment schedule', (
    WidgetTester tester,
  ) async {
    final transactions = <Map<String, dynamic>>[];
    final jadwal = <Map<String, dynamic>>[];
    final pembayaran = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async =>
            transactions.map((item) => {...item}).toList(),
        muatAngsuran: () async => pembayaran.map((item) => {...item}).toList(),
        muatJadwalAngsuran: () async =>
            jadwal.map((item) => {...item}).toList(),
        simpanTransaksi: (transaksi) async {
          transactions.add({...transaksi, 'id': 1, 'total_terbayar': 0});
          final rencana =
              transaksi['jadwal_angsuran'] as List<Map<String, dynamic>>;
          for (var index = 0; index < rencana.length; index++) {
            jadwal.add({
              ...rencana[index],
              'id': index + 1,
              'transaksi_id': 1,
              'nomor': index + 1,
              'angsuran_id': null,
            });
          }
          return 1;
        },
        aturJadwalAngsuran:
            ({
              required int transaksiId,
              required int jadwalId,
              required bool sudahDibayar,
              int pengaruhiSaldo = 0,
              int? rekeningId,
              String? buktiPembayaran,
            }) async {
              final item = jadwal.singleWhere((item) => item['id'] == jadwalId);
              if (sudahDibayar) {
                final id = pembayaran.length + 1;
                item['angsuran_id'] = id;
                pembayaran.add({
                  'id': id,
                  'transaksi_id': transaksiId,
                  'nominal': item['nominal'],
                  'tanggal': DateFormat('yyyy-MM-dd').format(DateTime.now()),
                  'keterangan': '',
                  'gunakan_nomor_urut': 1,
                });
                transactions.single['total_terbayar'] =
                    (transactions.single['total_terbayar'] as int) +
                    (item['nominal'] as int);
              } else {
                final paymentId = item['angsuran_id'];
                pembayaran.removeWhere((item) => item['id'] == paymentId);
                item['angsuran_id'] = null;
                transactions.single['total_terbayar'] = pembayaran.fold<int>(
                  0,
                  (total, item) => total + (item['nominal'] as int),
                );
              }
            },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('judul-transaksi')),
      'Pinjaman bulanan',
    );
    await tester.enterText(find.byKey(const Key('nama-orang-transaksi')), 'A');
    await tester.enterText(
      find.byKey(const Key('nominal-transaksi')),
      '100000000',
    );
    await tester.tap(find.byKey(const Key('sistem-cicilan')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('uang-muka-transaksi')),
      '12000000',
    );
    await tester.enterText(find.byKey(const Key('jumlah-bulan-cicilan')), '12');
    await tester.pumpAndSettle();
    expect(find.text('Rp 7.333.333'), findsWidgets);
    await tester.ensureVisible(find.text('Simpan Catatan'));
    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);

    expect(jadwal, hasLength(12));
    expect(jadwal.map((item) => item['nominal']), [
      ...List<int>.filled(11, 7333333),
      7333337,
    ]);
    expect(transactions.single['nominal'], 100000000);
    expect(transactions.single['uang_muka'], 12000000);
    expect(transactions.single['catat_uang_muka'], isTrue);
    expect(transactions.single['pengaruhi_saldo'], 1);
    expect(transactions.single['rekening_id'], 1);
    expect(transactions.single['bunga_cicilan'], 0);
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-a-hutang')));
    await tester.pumpAndSettle();
    expect(find.text('Dengan sistem cicilan'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jadwal-tagihan-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nominal-cicilan')), findsNothing);
    expect(find.byKey(const Key('keterangan-cicilan')), findsNothing);
    expect(find.byKey(const Key('gunakan-nomor-urut')), findsNothing);
    final tabJadwal = find.byKey(const Key('tab-jadwal'));
    final tabRiwayat = find.byKey(const Key('tab-riwayat'));
    final detailScrollable = find.descendant(
      of: find.byKey(const Key('detail-hutang-piutang')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      tabJadwal,
      250,
      scrollable: detailScrollable.first,
    );
    expect(find.byKey(const Key('tab-jadwal')), findsOneWidget);
    expect(find.byKey(const Key('tab-riwayat')), findsOneWidget);
    expect(find.byKey(const Key('lunasi-hutang-piutang')), findsNothing);
    await tester.ensureVisible(tabRiwayat);
    await tester.tap(tabRiwayat);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tab-riwayat-content')), findsOneWidget);
    expect(find.text('Belum ada pembayaran.'), findsOneWidget);
    await tester.ensureVisible(tabJadwal);
    await tester.tap(tabJadwal);
    await tester.pumpAndSettle();

    final checkbox = find.byKey(const ValueKey('jadwal-cicilan-1'));
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);

    final jadwalScrollable = find.descendant(
      of: find.byKey(const Key('tab-jadwal-content')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      checkbox,
      250,
      scrollable: jadwalScrollable.first,
    );
    expect(tester.widget<CheckboxListTile>(checkbox).value, isTrue);
    expect(
      tester.widget<Text>(find.text('Cicilan 1')).style?.decoration,
      TextDecoration.lineThrough,
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('jadwal-cicilan-12'))).dy,
      lessThan(tester.getTopLeft(checkbox).dy),
    );
    expect(pembayaran, hasLength(1));
    expect(pembayaran.single['nominal'], 7333333);
    expect(DateTime.tryParse(pembayaran.single['tanggal']), isNotNull);
    expect(pembayaran.single['gunakan_nomor_urut'], 1);
    expect(transactions.single['total_terbayar'], 7333333);
    await tester.ensureVisible(tabRiwayat);
    await tester.tap(tabRiwayat);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nomor-cicilan-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('menu-cicilan-1')), findsOneWidget);
  });

  testWidgets(
    'keeps principal fixed and applies down payment to custom installments',
    (WidgetTester tester) async {
      final transactions = <Map<String, dynamic>>[];
      await tester.pumpWidget(
        AplikasiKeuangan(
          muatTransaksi: () async => transactions,
          simpanTransaksi: (transaksi) async {
            transactions.add({...transaksi, 'id': 1, 'total_terbayar': 0});
            return 1;
          },
          keamanan: _keamananPalsu(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hutang'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('judul-transaksi')),
        'Pinjaman bulanan',
      );
      await tester.enterText(
        find.byKey(const Key('nama-orang-transaksi')),
        'A',
      );
      await tester.enterText(
        find.byKey(const Key('nominal-transaksi')),
        '30000000',
      );
      await tester.tap(find.byKey(const Key('sistem-cicilan')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('uang-muka-transaksi')),
        '6000000',
      );
      await tester.ensureVisible(
        find.byKey(const Key('metode-jadwal-cicilan')),
      );
      await tester.tap(find.byKey(const Key('metode-jadwal-cicilan')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tentukan sendiri').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('jumlah-bulan-cicilan')),
        '12',
      );
      await tester.enterText(
        find.byKey(const Key('nominal-cicilan-bulanan')),
        '3000000',
      );
      await tester.pumpAndSettle();
      expect(find.text('Jadwal cicilan (12 bulan)'), findsOneWidget);
      expect(find.text('Rp 2.500.000'), findsWidgets);
      expect(find.textContaining('Rp 6.000.000'), findsOneWidget);
      final totalHutang = tester.widget<TextField>(
        find.byKey(const Key('nominal-transaksi')),
      );
      expect(totalHutang.readOnly, isFalse);
      expect(totalHutang.controller!.text, '30.000.000');

      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      await _konfirmasiJikaMuncul(tester);
      final jadwal =
          transactions.single['jadwal_angsuran'] as List<Map<String, dynamic>>;
      expect(transactions.single['nominal'], 30000000);
      expect(transactions.single['uang_muka'], 6000000);
      expect(transactions.single['bunga_cicilan'], 6000000);
      expect(jadwal, hasLength(12));
      expect(jadwal.map((item) => item['nominal']), List.filled(12, 2500000));
    },
  );

  testWidgets('shows remaining debt without partial payment controls', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Hutang A',
            'nominal': 100,
            'jenis': 'hutang',
            'tanggal': '13 Nov 2026',
            'lunas': 0,
            'total_terbayar': 50,
          },
        ],
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belum dicatat'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('hutang-piutang-1')),
        matching: find.text('Rp 50'),
      ),
      findsOneWidget,
    );

    expect(find.text('Tanpa sistem cicilan'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('hutang-piutang-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail-hutang-piutang')), findsNothing);
    expect(find.byKey(const Key('tab-jadwal')), findsNothing);
    expect(find.byKey(const Key('tab-riwayat')), findsNothing);
    expect(find.byKey(const Key('judul-transaksi')), findsOneWidget);
    expect(find.byKey(const Key('nominal-transaksi')), findsOneWidget);
    expect(find.byKey(const Key('tanggal-edit-transaksi')), findsOneWidget);
    expect(find.byKey(const Key('pengaruhi-saldo-tagihan')), findsOneWidget);
    expect(find.byKey(const Key('lunasi-hutang-piutang')), findsNothing);
  });

  for (final contoh in [
    (jenis: 'hutang', cicilan: false, lunas: false),
    (jenis: 'hutang', cicilan: true, lunas: false),
    (jenis: 'piutang', cicilan: false, lunas: true),
    (jenis: 'piutang', cicilan: true, lunas: true),
  ]) {
    testWidgets('centers transaction icons for $contoh', (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const judul = 'Keterangan transaksi yang sangat panjang agar terpotong';
      await tester.pumpWidget(
        AplikasiKeuangan(
          keamanan: _keamananPalsu(),
          muatTransaksi: () async => [
            {
              'id': 1,
              'judul': judul,
              'nama_orang': 'Dina',
              'nominal': 100,
              'jenis': contoh.jenis,
              'tanggal': '2026-01-01',
              'lunas': contoh.lunas ? 1 : 0,
              'total_terbayar': contoh.lunas ? 100 : 0,
            },
          ],
          muatJadwalAngsuran: () async => contoh.cicilan
              ? [
                  {
                    'id': 1,
                    'transaksi_id': 1,
                    'nomor': 1,
                    'nominal': 100,
                    'tanggal_jatuh_tempo': '2026-01-01',
                  },
                ]
              : [],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hutang'));
      await tester.pumpAndSettle();
      if (contoh.lunas) {
        await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
        await tester.pumpAndSettle();
      }
      await tester.tap(
        find.byKey(ValueKey('grup-tagihan-dina-${contoh.jenis}')),
      );
      await tester.pumpAndSettle();
      final baris = find.byKey(const ValueKey('hutang-piutang-1'));
      final jenis = find.byKey(const ValueKey('jenis-tagihan-1'));
      expect(
        tester.getCenter(jenis).dy,
        closeTo(tester.getCenter(baris).dy, 0.1),
      );
      expect(
        tester.getTopRight(find.text(judul)).dx,
        lessThan(tester.getTopLeft(jenis).dx),
      );
      if (contoh.cicilan) {
        final jadwal = find.byKey(const ValueKey('jadwal-tagihan-1'));
        expect(
          tester.getCenter(jadwal).dy,
          closeTo(tester.getCenter(jenis).dy, 0.1),
        );
        expect(tester.widget<IconButton>(jadwal).onPressed, isNotNull);
      }
      if (contoh.lunas) {
        final hapus = find.byKey(const ValueKey('hapus-tagihan-1'));
        expect(
          tester.getCenter(hapus).dy,
          closeTo(tester.getCenter(jenis).dy, 0.1),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('person profile settles the remaining non-installment balance', (
    WidgetTester tester,
  ) async {
    final transaksi = <String, dynamic>{
      'id': 1,
      'judul': 'Biaya renovasi',
      'nama_orang': 'Dina',
      'nominal': 100000,
      'jenis': 'hutang',
      'tanggal': _tanggal(DateTime.now()),
      'lunas': 0,
      'total_terbayar': 30000,
      'ditandai_lunas': 0,
    };
    final pembayaran = <Map<String, dynamic>>[
      {
        'id': 4,
        'nama_kunci': 'dina',
        'jenis': 'hutang',
        'siklus_tagihan': 0,
        'nominal': 20000,
        'tanggal': _tanggal(DateTime.now()),
        'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
      },
    ];
    var jumlahPanggilan = 0;
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          transaksi,
          {
            'id': 2,
            'judul': 'Cicilan',
            'nama_orang': 'Dina',
            'nominal': 20000,
            'jenis': 'hutang',
            'tanggal': _tanggal(DateTime.now()),
            'lunas': 0,
            'total_terbayar': 0,
          },
        ],
        muatJadwalAngsuran: () async => [
          {
            'id': 1,
            'transaksi_id': 2,
            'nomor': 1,
            'nominal': 20000,
            'tanggal_jatuh_tempo': '2027-01-01',
            'angsuran_id': null,
          },
        ],
        muatPembayaranKelompok: () async => pembayaran,
        keamanan: _keamananPalsu(),
        catatArusTagihan:
            ({
              required namaOrang,
              required jenis,
              required terima,
              required nominal,
              required tanggal,
              required keterangan,
              siklusTagihan,
              pengaruhiSaldo = 0,
              rekeningId,
              buktiPembayaran,
            }) async {
              jumlahPanggilan++;
              expect(nominal, 50000);
              expect(terima, isFalse);
              expect(pengaruhiSaldo, 0);
              expect(rekeningId, isNull);
              pembayaran.add({
                'id': 5,
                'nama_kunci': 'dina',
                'jenis': jenis,
                'siklus_tagihan': siklusTagihan,
                'nominal': nominal,
                'tanggal': tanggal,
                'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
              });
            },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-dina-hutang')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('tandai-lunas-1')), findsNothing);
    await tester.tap(find.byKey(const Key('lunasi-kelompok-tagihan')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Rp 50.000'), findsWidgets);
    await tester.tap(find.text('Batal').last);
    await tester.pumpAndSettle();
    expect(jumlahPanggilan, 0);
    await tester.tap(find.byKey(const Key('lunasi-kelompok-tagihan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pengaruhi-saldo-tagihan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('konfirmasi-pembayaran')));
    await tester.pumpAndSettle();
    expect(jumlahPanggilan, 1);
    expect(find.text('Biaya renovasi'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.byKey(const Key('lunasi-kelompok-tagihan')))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<ListTile>(find.byKey(const ValueKey('hutang-piutang-1')))
          .onTap,
      isNull,
    );
    expect(find.byKey(const ValueKey('jadwal-tagihan-2')), findsOneWidget);
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pembayaran-kelompok-5')), findsOneWidget);
  });

  testWidgets('renames a person with validation and handles refresh failure', (
    tester,
  ) async {
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Satu',
        'nama_orang': 'Dina',
        'nominal': 100,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 2,
        'judul': 'Dua',
        'nama_orang': ' DINA ',
        'nominal': 50,
        'jenis': 'piutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 1,
        'total_terbayar': 50,
      },
      {
        'id': 3,
        'judul': 'Lain',
        'nama_orang': 'Budi',
        'nominal': 75,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 4,
        'judul': 'Harian',
        'nama_orang': 'Dina',
        'nominal': 20,
        'jenis': 'pengeluaran',
        'tanggal': _tanggal(DateTime.now()),
      },
    ];
    var failRename = true;
    var failReload = false;
    var calls = 0;
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async {
          if (failReload) {
            failReload = false;
            throw StateError('Gagal memuat');
          }
          return transactions;
        },
        ubahNamaOrangTagihan: (oldName, newName) async {
          calls++;
          if (failRename) throw StateError('Gagal mengubah nama');
          for (final item in transactions) {
            if ((item['jenis'] == 'hutang' || item['jenis'] == 'piutang') &&
                kunciNamaTagihan(item['nama_orang'] as String) == oldName) {
              item['nama_orang'] = newName;
            }
          }
          failReload = true;
          return 2;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-dina-hutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-aksi-kelompok-tagihan')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kirim-tagihan-whatsapp')), findsOneWidget);
    expect(
      find.byKey(const Key('ubah-kontak-kelompok-tagihan')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('ubah-nama-kelompok-tagihan')), findsOneWidget);
    expect(find.byKey(const Key('hapus-kelompok-tagihan')), findsOneWidget);
    await tester.tap(find.byKey(const Key('ubah-nama-kelompok-tagihan')));
    await tester.pumpAndSettle();

    final name = find.byKey(const Key('nama-kelompok-tagihan'));
    final save = find.byKey(const Key('simpan-nama-kelompok-tagihan'));
    await tester.enterText(name, '   ');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Nama orang tidak boleh kosong.'), findsOneWidget);
    await tester.enterText(name, ' bUDI ');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Nama orang sudah digunakan.'), findsOneWidget);
    expect(calls, 0);
    await tester.enterText(name, 'Sari');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Gagal mengubah nama'), findsOneWidget);
    failRename = false;
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('detail-orang-sari-hutang')),
      findsOneWidget,
    );
    expect(
      find.text('Nama berhasil diubah, tetapi data gagal diperbarui.'),
      findsOneWidget,
    );
    expect(transactions.map((item) => item['nama_orang']).toList(), [
      'Sari',
      'Sari',
      'Budi',
      'Dina',
    ]);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-sari-hutang')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-sari-piutang')),
      findsOneWidget,
    );
  });

  testWidgets('group delete can be cancelled, reports failure and is guarded', (
    tester,
  ) async {
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Satu',
        'nama_orang': 'Dina',
        'nominal': 100,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 2,
        'judul': 'Dua',
        'nama_orang': 'DINA',
        'nominal': 50,
        'jenis': 'piutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 1,
        'total_terbayar': 50,
      },
      {
        'id': 3,
        'judul': 'Lain',
        'nama_orang': 'Budi',
        'nominal': 75,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 4,
        'judul': 'Harian',
        'nama_orang': 'Dina',
        'nominal': 20,
        'jenis': 'pengeluaran',
        'tanggal': _tanggal(DateTime.now()),
      },
    ];
    final completion = Completer<int>();
    var calls = 0;
    var failReload = false;
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async {
          if (failReload) throw StateError('Gagal memuat');
          return transactions;
        },
        hapusTagihanOrang: (name, jenis, siklus) async {
          calls++;
          if (calls == 1) throw StateError('Gagal menghapus');
          final count = await completion.future;
          transactions.removeWhere(
            (item) =>
                item['jenis'] == jenis &&
                (item['siklus_tagihan'] as int? ?? 0) == siklus &&
                kunciNamaTagihan(item['nama_orang'] as String) == name,
          );
          failReload = true;
          return count;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-dina-hutang')));
    await tester.pumpAndSettle();
    final menu = find.byKey(const Key('menu-aksi-kelompok-tagihan'));
    final delete = find.byKey(const Key('hapus-kelompok-tagihan'));
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('konfirmasi-hapus-kelompok-tagihan')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Gagal menghapus'), findsOneWidget);
    expect(transactions, hasLength(4));
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('konfirmasi-hapus-kelompok-tagihan')),
    );
    await tester.pump();
    expect(tester.widget<PopupMenuButton<dynamic>>(menu).enabled, isFalse);
    completion.complete(1);
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(transactions.map((item) => item['id']).toList(), [2, 3, 4]);
    expect(
      find.byKey(const ValueKey('detail-orang-dina-hutang')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-hutang')),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(
      find.text('Catatan dihapus, tetapi data gagal diperbarui.'),
      findsOneWidget,
    );
  });

  for (final theme in ['light', 'dark']) {
    testWidgets(
      'person summary fits a narrow screen with large text in $theme',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({
          'pengaturan_tema': theme,
          'pengaturan_ukuran_teks': 'large',
        });
        await tester.pumpWidget(
          AplikasiKeuangan(
            keamanan: _keamananPalsu(),
            muatTransaksi: () async => [
              {
                'id': 1,
                'judul': 'Pinjaman',
                'nama_orang': 'Nama orang yang sangat panjang',
                'nominal': 1000000000,
                'jenis': 'hutang',
                'tanggal': _tanggal(DateTime.now()),
                'lunas': 0,
                'total_terbayar': 0,
              },
            ],
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hutang'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            const ValueKey(
              'grup-tagihan-nama orang yang sangat panjang-hutang',
            ),
          ),
        );
        await tester.pumpAndSettle();
        tester.view.physicalSize = const Size(320, 800);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('ringkasan-orang-0')), findsOneWidget);
        expect(find.byKey(const ValueKey('ringkasan-orang-1')), findsOneWidget);
        expect(find.byKey(const ValueKey('ringkasan-orang-2')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('edits and deletes payment history and reopens a paid debt', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final payments = <Map<String, dynamic>>[
      {'id': 1, 'transaksi_id': 1, 'nominal': 60, 'tanggal': '2020-01-01'},
      {'id': 2, 'transaksi_id': 1, 'nominal': 40, 'tanggal': '2026-01-02'},
    ];
    final jadwal = <Map<String, dynamic>>[
      {
        'id': 1,
        'transaksi_id': 1,
        'nomor': 1,
        'nominal': 60,
        'tanggal_jatuh_tempo': '2020-01-01',
        'angsuran_id': 1,
      },
      {
        'id': 2,
        'transaksi_id': 1,
        'nomor': 2,
        'nominal': 40,
        'tanggal_jatuh_tempo': '2026-01-02',
        'angsuran_id': 2,
      },
    ];
    var failEdit = true;
    var failDelete = true;
    var deleteCalls = 0;
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async {
          final total = payments.fold<int>(
            0,
            (sum, p) => sum + (p['nominal'] as int),
          );
          return [
            {
              'id': 1,
              'judul': 'Pinjaman',
              'nama_orang': 'Dina',
              'nominal': 100,
              'jenis': 'hutang',
              'tanggal': _tanggal(DateTime.now()),
              'lunas': total == 100 ? 1 : 0,
              'total_terbayar': total,
            },
          ];
        },
        muatAngsuran: () async => payments.map((item) => {...item}).toList(),
        muatJadwalAngsuran: () async =>
            jadwal.map((item) => {...item}).toList(),
        ubahAngsuran:
            ({
              required transaksiId,
              required angsuranId,
              required nominal,
              required tanggal,
            }) async {
              if (failEdit) throw StateError('Gagal mengubah cicilan');
              final item = payments.firstWhere(
                (payment) => payment['id'] == angsuranId,
              );
              item['nominal'] = nominal;
              item['tanggal'] = tanggal;
            },
        hapusAngsuran: ({required transaksiId, required angsuranId}) async {
          deleteCalls++;
          if (failDelete) throw StateError('Gagal menghapus cicilan');
          payments.removeWhere((payment) => payment['id'] == angsuranId);
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-dina-hutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jadwal-tagihan-1')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('tab-riwayat')));
    await tester.tap(find.byKey(const Key('tab-riwayat')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu-cicilan-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ubah-cicilan-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('ubah-nominal-cicilan')), '70');
    await tester.tap(find.byKey(const Key('simpan-ubah-cicilan')));
    await tester.pumpAndSettle();
    expect(find.text('Nominal cicilan melebihi sisa tagihan.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('ubah-nominal-cicilan')), '20');
    await tester.tap(find.byKey(const Key('simpan-ubah-cicilan')));
    await tester.pumpAndSettle();
    expect(find.text('Gagal mengubah cicilan'), findsOneWidget);
    expect(payments.first['nominal'], 60);
    failEdit = false;
    await tester.tap(find.byKey(const ValueKey('menu-cicilan-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ubah-cicilan-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('ubah-nominal-cicilan')), '20');
    await tester.tap(find.byKey(const Key('ubah-tanggal-cicilan')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2').last);
    final ok = MaterialLocalizations.of(
      tester.element(find.byType(DatePickerDialog)),
    ).okButtonLabel;
    await tester.tap(find.text(ok));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('simpan-ubah-cicilan')));
    await tester.pumpAndSettle();
    expect(payments.first['tanggal'], '2020-01-02');
    expect(find.text('Sisa tagihan: Rp 40'), findsOneWidget);
    expect(find.byKey(const Key('nominal-cicilan')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('menu-cicilan-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('hapus-cicilan-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(deleteCalls, 0);
    await tester.tap(find.byKey(const ValueKey('menu-cicilan-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('hapus-cicilan-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('konfirmasi-hapus-cicilan')));
    await tester.pumpAndSettle();
    expect(find.text('Gagal menghapus cicilan'), findsOneWidget);
    expect(payments, hasLength(2));
    failDelete = false;
    await tester.tap(find.byKey(const ValueKey('menu-cicilan-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('hapus-cicilan-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('konfirmasi-hapus-cicilan')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('menu-cicilan-2')), findsNothing);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('nomor-cicilan-1'))),
      ),
      '1',
    );
    expect(find.text('Sisa tagihan: Rp 80'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Hutang'), findsOneWidget);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
      ),
      'Rp 80',
    );
  });

  testWidgets('same person has separate debt and receivable details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Dipinjamkan',
        'nama_orang': 'Budi',
        'nominal': 100,
        'jenis': 'piutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 20,
      },
      {
        'id': 2,
        'judul': 'Dipinjam',
        'nama_orang': 'Budi',
        'nominal': 60,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 10,
      },
      {
        'id': 3,
        'judul': 'Lunas manual',
        'nama_orang': 'Budi',
        'nominal': 300,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'ditandai_lunas': 1,
        'total_terbayar': 0,
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => transactions,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-hutang')));
    await tester.pumpAndSettle();
    expect(find.text('Hutang • Belum dibayar'), findsOneWidget);
    expect(find.text('Pembayaran'), findsWidgets);
    expect(
      find.descendant(
        of: find.byKey(const Key('tagihan-belum-dibayar')),
        matching: find.text('Belum dibayar'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('tagihan-sudah-dibayar')),
        matching: find.text('Pembayaran'),
      ),
      findsOneWidget,
    );
    final appBarOrang = find.byKey(const Key('appbar-detail-orang'));
    expect(
      tester.widget<AppBar>(appBarOrang).automaticallyImplyLeading,
      isFalse,
    );
    expect(AppBarTheme.of(tester.element(appBarOrang)).titleSpacing, 16);
    final ikonProfil = tester.widget<Container>(
      find.byKey(const Key('ikon-profil-detail-orang')),
    );
    final bingkaiProfil = ikonProfil.decoration! as BoxDecoration;
    expect(bingkaiProfil.shape, BoxShape.circle);
    expect(bingkaiProfil.border, isA<Border>());
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('status-tagihan-2'))).dy,
      greaterThan(
        tester.getTopLeft(find.byKey(const ValueKey('tanggal-tagihan-2'))).dy,
      ),
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-0'))),
      ),
      'Rp 360',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-1'))),
      ),
      'Rp 10',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
      ),
      'Rp 50',
    );
    expect(find.text('Hutang'), findsOneWidget);
    expect(find.text('Dipinjamkan'), findsNothing);
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
      ),
      'Rp 50',
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-belum-dibayar')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-piutang')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-piutang')));
    await tester.pumpAndSettle();
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-0'))),
      ),
      'Rp 100',
    );
    expect(find.text('Dipinjamkan'), findsOneWidget);
    expect(find.text('Dipinjam'), findsNothing);
  });

  testWidgets('receiving money adds a new debt without paying existing debt', (
    tester,
  ) async {
    var paid = 0;
    var calls = 0;
    var fail = true;
    final pending = Completer<void>();
    final transactions = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Pinjaman awal',
        'nama_orang': 'Budi',
        'nominal': 100,
        'jenis': 'hutang',
        'tanggal': '2020-01-01',
        'lunas': 0,
        'total_terbayar': paid,
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        keamanan: _keamananPalsu(),
        muatTransaksi: () async => transactions,
        catatArusTagihan:
            ({
              required namaOrang,
              required jenis,
              required terima,
              required nominal,
              required tanggal,
              required keterangan,
              int? siklusTagihan,
              int pengaruhiSaldo = 0,
              int? rekeningId,
              String? buktiPembayaran,
            }) async {
              calls++;
              expect(namaOrang, 'Budi');
              expect(jenis, 'hutang');
              expect(terima, isTrue);
              expect(nominal, 50);
              if (fail) throw StateError('Gagal mencatat');
              await pending.future;
              transactions.add({
                'id': 2,
                'judul': keterangan,
                'nama_orang': namaOrang,
                'nominal': nominal,
                'jenis': 'hutang',
                'tanggal': tanggal,
                'lunas': 0,
                'total_terbayar': 0,
              });
            },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-budi-hutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('terima-tagihan-budi')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('keterangan-arus-tagihan')),
      'Pinjaman baru',
    );
    final save = find.byKey(const Key('simpan-arus-tagihan'));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Masukkan nominal yang valid.'), findsOneWidget);
    expect(calls, 0);
    await tester.enterText(find.byKey(const Key('nominal-arus-tagihan')), '50');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Gagal mencatat'), findsOneWidget);
    expect(paid, 0);
    fail = false;
    await tester.tap(save);
    await tester.pump();
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    pending.complete();
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-0'))),
      ),
      'Rp 150',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-1'))),
      ),
      'Rp 0',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
      ),
      'Rp 150',
    );
    expect(find.text('Hutang'), findsOneWidget);
  });

  testWidgets('person page isolates debts and refreshes after status changes', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final transaksi = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Hutang Dina',
        'nama_orang': 'Dina',
        'nominal': 100,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 2,
        'judul': 'Piutang Dina',
        'nama_orang': ' DINA ',
        'nominal': 50,
        'jenis': 'piutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 3,
        'judul': 'Hutang Budi',
        'nama_orang': 'Budi',
        'nominal': 75,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 0,
        'total_terbayar': 0,
      },
      {
        'id': 4,
        'judul': 'Transaksi harian',
        'nama_orang': 'Dina',
        'nominal': 20,
        'jenis': 'pengeluaran',
        'tanggal': _tanggal(DateTime.now()),
      },
    ];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transaksi,
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-dina-hutang')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('detail-orang-dina-hutang')),
      findsOneWidget,
    );
    expect(find.text('Hutang Dina'), findsOneWidget);
    expect(find.text('Piutang Dina'), findsNothing);
    expect(find.text('Hutang Budi'), findsNothing);
    expect(find.text('Transaksi harian'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-dina-hutang')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('grup-tagihan-dina-piutang')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-dina-piutang')));
    await tester.pumpAndSettle();
    expect(find.text('Piutang Dina'), findsOneWidget);
    expect(find.text('Hutang Dina'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grup-tagihan-budi-hutang')),
      findsOneWidget,
    );
  });

  testWidgets('shows grouped balances and distinguishes paid transactions', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tanggal = _tanggal(DateTime.now());
    final pembayaranKelompok = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => [
          {
            'id': 1,
            'judul': 'Pinjaman',
            'nama_orang': 'Dina',
            'nominal': 100,
            'jenis': 'hutang',
            'tanggal': tanggal,
            'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
            'lunas': 0,
            'total_terbayar': 50,
          },
          {
            'id': 2,
            'judul': 'Diberikan',
            'nama_orang': 'Dina',
            'nominal': 80,
            'jenis': 'piutang',
            'tanggal': tanggal,
            'lunas': 0,
            'total_terbayar': 0,
          },
          {
            'id': 3,
            'judul': 'Lunas',
            'nama_orang': 'Dina',
            'nominal': 200,
            'jenis': 'hutang',
            'tanggal': tanggal,
            'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
            'lunas': 1,
            'total_terbayar': 200,
          },
          {
            'id': 4,
            'judul': 'Lunas manual',
            'nama_orang': 'Dina',
            'nominal': 100,
            'jenis': 'piutang',
            'tanggal': tanggal,
            'lunas': 0,
            'ditandai_lunas': 1,
            'total_terbayar': 0,
          },
        ],
        muatPembayaranKelompok: () async => pembayaranKelompok,
        keamanan: _keamananPalsu(),
        catatArusTagihan:
            ({
              required String namaOrang,
              required String jenis,
              required bool terima,
              required int nominal,
              required String tanggal,
              required String keterangan,
              int? siklusTagihan,
              int pengaruhiSaldo = 0,
              int? rekeningId,
              String? buktiPembayaran,
            }) async {
              pembayaranKelompok.add({
                'id': 1,
                'nama_kunci': 'dina',
                'jenis': jenis,
                'siklus_tagihan': siklusTagihan,
                'nominal': nominal,
                'tanggal': tanggal,
                'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
              });
            },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();

    final hutang = find.text('Hutang: Rp 50');
    final piutang = find.text('Piutang: Rp 80');
    final barisHutang = find.byKey(const ValueKey('grup-tagihan-dina-hutang'));
    final barisPiutang = find.byKey(
      const ValueKey('grup-tagihan-dina-piutang'),
    );
    final nama = find.descendant(of: barisHutang, matching: find.text('Dina'));
    expect(tester.getTopLeft(nama).dy, lessThan(tester.getTopLeft(hutang).dy));
    expect(
      tester.getTopLeft(hutang).dy,
      lessThan(tester.getTopLeft(piutang).dy),
    );
    expect(find.textContaining('2 transaksi'), findsNothing);
    final kartuHutang = tester.widget<Card>(
      find.ancestor(of: barisHutang, matching: find.byType(Card)).first,
    );
    final kartuPiutang = tester.widget<Card>(
      find.ancestor(of: barisPiutang, matching: find.byType(Card)).first,
    );
    expect(kartuHutang.color, isNot(kartuPiutang.color));
    await tester.tap(barisHutang);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('hutang-piutang-1')),
        matching: find.text('Rp 50'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('dari Rp'), findsNothing);
    expect(find.text('Diberikan'), findsNothing);
    final ikonHutang = tester.widget<Image>(
      find.byKey(const ValueKey('jenis-tagihan-1')),
    );
    expect(ikonHutang.image, isA<AssetImage>());
    expect(
      (ikonHutang.image as AssetImage).assetName,
      'assets/icons/hutang_menerima_uang.png',
    );
    final latarIkonHutang =
        tester
                .widget<DecoratedBox>(
                  find
                      .ancestor(
                        of: find.byKey(const ValueKey('jenis-tagihan-1')),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(find.byKey(const ValueKey('hapus-tagihan-1')), findsNothing);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-0'))),
      ),
      'Rp 300',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-1'))),
      ),
      'Rp 250',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
      ),
      'Rp 50',
    );
    expect(find.text('Hutang'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-belum-dibayar')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(barisPiutang);
    await tester.pumpAndSettle();
    await tester.tap(barisPiutang);
    await tester.pumpAndSettle();
    expect(find.text('Diberikan'), findsOneWidget);
    expect(find.text('Pinjaman'), findsNothing);
    final ikonPiutang = tester.widget<Image>(
      find.byKey(const ValueKey('jenis-tagihan-2')),
    );
    expect(ikonPiutang.image, isA<AssetImage>());
    expect(
      (ikonPiutang.image as AssetImage).assetName,
      'assets/icons/piutang_memberi_uang.png',
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(barisHutang);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('lunasi-kelompok-tagihan')));
    await tester.pumpAndSettle();
    await _konfirmasiJikaMuncul(tester);
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
      ),
      'Rp 0',
    );

    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-0'))),
      ),
      'Rp 300',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-1'))),
      ),
      'Rp 300',
    );
    expect(
      _bacaDataText(
        tester.widget(find.byKey(const ValueKey('ringkasan-orang-2'))),
      ),
      'Rp 0',
    );
    final latarIkonLunas =
        tester
                .widget<DecoratedBox>(
                  find
                      .ancestor(
                        of: find.byKey(const ValueKey('jenis-tagihan-3')),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(latarIkonLunas.color, isNot(latarIkonHutang.color));
  });

  testWidgets('confirms deletion of a paid transaction and handles failure', (
    WidgetTester tester,
  ) async {
    final transaksi = <Map<String, dynamic>>[
      {
        'id': 1,
        'judul': 'Pinjaman lunas',
        'nama_orang': 'Dina',
        'nominal': 100,
        'jenis': 'hutang',
        'tanggal': _tanggal(DateTime.now()),
        'lunas': 1,
        'total_terbayar': 100,
      },
    ];
    var jumlahPanggilan = 0;
    await tester.pumpWidget(
      AplikasiKeuangan(
        muatTransaksi: () async => transaksi,
        hapusTransaksi: (id) async {
          expect(id, 1);
          jumlahPanggilan++;
          if (jumlahPanggilan == 1) return 0;
          transaksi.removeWhere((item) => item['id'] == id);
          return 1;
        },
        keamanan: _keamananPalsu(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagihan-sudah-dibayar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grup-tagihan-dina-hutang')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('hapus-tagihan-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(jumlahPanggilan, 0);
    expect(transaksi, hasLength(1));

    await tester.tap(find.byKey(const ValueKey('hapus-tagihan-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('konfirmasi-hapus-tagihan')));
    await tester.pumpAndSettle();
    expect(find.text('Transaksi tidak ditemukan.'), findsOneWidget);
    expect(transaksi, hasLength(1));

    await tester.tap(find.byKey(const ValueKey('hapus-tagihan-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('konfirmasi-hapus-tagihan')));
    await tester.pumpAndSettle();
    expect(transaksi, isEmpty);
    expect(
      find.text('Belum ada transaksi yang sudah dibayar.'),
      findsOneWidget,
    );
  });

  test('normalizes phone numbers for WhatsApp links', () {
    expect(normalisasiNomorWhatsapp('0812-3456-7890'), '6281234567890');
    expect(normalisasiNomorWhatsapp('+62 812 3456 7890'), '6281234567890');
    expect(normalisasiNomorWhatsapp('81234567890'), '6281234567890');
    expect(nomorWhatsappValid('abc'), isFalse);
  });
}
