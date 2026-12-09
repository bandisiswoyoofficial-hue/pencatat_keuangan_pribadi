import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart' hide Text;

import '../widgets/ikon_judul_appbar.dart';

import 'package:flutter/services.dart';

import '../services/app_security.dart';
import '../services/google_drive_backup.dart';
import '../constants/localization.dart';
import 'pemulihan_pin.dart';

typedef PembangunHalamanAplikasi = Widget Function(
  AppSecurityService keamanan,
  LayananCadanganGoogle layananGoogle,
  Future<void> Function() perbaruiKeamanan,
);

class GerbangAkses extends StatefulWidget {
  const GerbangAkses({
    super.key,
    required this.pembangunHalaman,
    this.keamanan,
    this.layananGoogle,
    this.pemulihanPin,
    this.tautanPemulihan,
  });

  final PembangunHalamanAplikasi pembangunHalaman;
  final AppSecurityService? keamanan;
  final LayananCadanganGoogle? layananGoogle;
  final LayananPemulihanPin? pemulihanPin;
  final Stream<Uri>? tautanPemulihan;

  @override
  State<GerbangAkses> createState() => _GerbangAksesState();
}

class _GerbangAksesState extends State<GerbangAkses>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AppSecurityService _keamanan;
  late final LayananCadanganGoogle _layananGoogle;
  bool _siap = false;
  late final AnimationController _animasiPembuka;
  late final Animation<double> _kurvaPembuka;
  bool _terkunci = false;
  bool _proteksiAktif = false;
  bool _pinTersimpan = false;
  bool _pengaturanGagalDibaca = false;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final TextEditingController _pinController;
  String? _pesanError;
  bool _memuatLogin = false;
  bool _kunciSaatKembali = false;
  late final LayananPemulihanPin _pemulihan;
  StreamSubscription<Uri>? _tautanSubscription;
  Uri? _tautanMenunggu;

  @override
  void initState() {
    super.initState();
    _keamanan = widget.keamanan ?? AppSecurityService();
    _layananGoogle = widget.layananGoogle ?? GoogleDriveBackupService();
    _pemulihan = widget.pemulihanPin ?? PemulihanPin(_keamanan);
    _pinController = TextEditingController();
    _animasiPembuka =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 800),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() {});
          }
        });
    _kurvaPembuka = CurvedAnimation(
      parent: _animasiPembuka,
      curve: Curves.easeOutCubic,
    );
    _animasiPembuka.forward();
    WidgetsBinding.instance.addObserver(this);
    _muatKeamanan(awal: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_tautanSubscription?.cancel());
    _animasiPembuka.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _muatKeamanan({bool awal = false}) async {
    try {
      final pinTersimpan = await _keamanan.pinTersimpan;
      if (!mounted) return;
      setState(() {
        _pinTersimpan = pinTersimpan;
        _proteksiAktif = pinTersimpan;
        if (awal) {
          _terkunci = _proteksiAktif;
          _siap = true;
        }
        _pengaturanGagalDibaca = false;
        _pesanError = null;
      });
      if (awal && pinTersimpan) unawaited(_mulaiTautanPemulihan());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _pesanError = 'Pengaturan kunci aplikasi gagal dibaca: $error';
        _pengaturanGagalDibaca = true;
        _siap = true;
        if (awal) _terkunci = true;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _kunciSaatKembali = true;
    } else if (state == AppLifecycleState.resumed && _kunciSaatKembali) {
      _kunciSaatKembali = false;
      if (_proteksiAktif && mounted) {
        setState(() {
          _terkunci = true;
          _pinController.clear();
          _pesanError = null;
        });
        unawaited(_mulaiTautanPemulihan());
      }
    }
  }

  Future<void> _siapkanTautanPemulihan() async {
    if (!_pemulihan.tersedia || _tautanSubscription != null) return;
    if (await _keamanan.akunPemulihan == null || !mounted) return;
    if (_tautanSubscription != null) return;
    _tautanSubscription = (widget.tautanPemulihan ?? AppLinks().uriLinkStream)
        .listen(
          (uri) => unawaited(_terimaTautanPemulihan(uri)),
          onError: (Object error) {
            if (mounted) {
              setState(() => _pesanError = 'Tautan gagal dibaca: $error');
            }
          },
        );
  }

  Future<void> _mulaiTautanPemulihan() async {
    try {
      await _siapkanTautanPemulihan();
    } catch (error) {
      if (mounted) {
        setState(() => _pesanError = 'Pemulihan gagal dimuat: $error');
      }
    }
  }

  Future<void> _terimaTautanPemulihan(Uri uri) async {
    if (!_terkunci) return;
    if (_memuatLogin) {
      _tautanMenunggu = uri;
      return;
    }
    setState(() {
      _memuatLogin = true;
      _pesanError = null;
    });
    try {
      final berhasil = await _pemulihan.verifikasiTautan(uri);
      if (berhasil && mounted && _terkunci) {
        await _aturPinBaru();
      } else if (mounted && !berhasil) {
        setState(() => _pesanError = 'Tautan tidak valid atau tidak diminta.');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _pesanError = 'Verifikasi email gagal: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _memuatLogin = false);
        _prosesTautanMenunggu();
      }
    }
  }

  void _prosesTautanMenunggu() {
    final tautan = _tautanMenunggu;
    _tautanMenunggu = null;
    if (tautan != null && _terkunci) {
      unawaited(_terimaTautanPemulihan(tautan));
    }
  }

  Future<void> _lupaPin() async {
    ({String uid, String email})? akun;
    try {
      akun = await _keamanan.akunPemulihan;
    } catch (error) {
      if (mounted) {
        setState(() => _pesanError = 'Akun pemulihan gagal dibaca: $error');
      }
      return;
    }
    if (!mounted) return;
    if (akun == null) {
      setState(
        () => _pesanError =
            'Akun pemulihan belum dihubungkan sebelum PIN terlupa.',
      );
      return;
    }
    final emailPemulihan = akun.email;
    final pilihan = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text.label('Lupa PIN'),
        content: Text('Verifikasi akun pemulihan: $emailPemulihan'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text.label('Batal'),
          ),
          TextButton(
            key: const Key('pulihkan-pin-google'),
            onPressed: () => Navigator.pop(context, 'google'),
            child: const Text.label('Akun Google'),
          ),
          TextButton(
            key: const Key('masukkan-tautan-pemulihan'),
            onPressed: () => Navigator.pop(context, 'tautan'),
            child: const Text.label('Masukkan tautan email'),
          ),
          FilledButton(
            key: const Key('pulihkan-pin-email'),
            onPressed: () => Navigator.pop(context, 'email'),
            child: const Text.label('Kirim tautan email'),
          ),
        ],
      ),
    );
    if (pilihan == null || !mounted) return;
    if (pilihan == 'tautan') {
      await _masukkanTautanPemulihan();
      return;
    }
    setState(() {
      _memuatLogin = true;
      _pesanError = null;
    });
    try {
      if (pilihan == 'email') {
        await _siapkanTautanPemulihan();
        await _pemulihan.kirimTautan();
        if (mounted) {
          setState(
            () =>
                _pesanError = 'Tautan dikirim. Buka email pada perangkat ini.',
          );
        }
      } else if (await _pemulihan.verifikasiGoogle()) {
        await _keamanan.aturPermintaanPemulihan(false);
        if (mounted && _terkunci) await _aturPinBaru();
      }
    } catch (error) {
      if (mounted) setState(() => _pesanError = 'Pemulihan PIN gagal: $error');
    } finally {
      if (mounted) {
        setState(() => _memuatLogin = false);
        _prosesTautanMenunggu();
      }
    }
  }

  Future<void> _masukkanTautanPemulihan() async {
    var tautan = '';
    final hasil = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text.label('Masukkan tautan email'),
        content: TextField(
          key: const Key('tautan-pemulihan-input'),
          onChanged: (value) => tautan = value.trim(),
          decoration: InputDecoration(
            labelText: teksLokal(context, 'Tautan dari email'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text.label('Batal'),
          ),
          FilledButton(
            key: const Key('verifikasi-tautan-pemulihan'),
            onPressed: () => Navigator.pop(context, tautan),
            child: const Text.label('Verifikasi'),
          ),
        ],
      ),
    );
    if (hasil == null || !mounted) return;
    final uri = Uri.tryParse(hasil);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      setState(() => _pesanError = 'Tautan tidak valid atau tidak diminta.');
      return;
    }
    await _terimaTautanPemulihan(uri);
  }

  Future<void> _aturPinBaru() async {
    var pin = '';
    var konfirmasi = '';
    String? error;
    var menyimpan = false;
    final tersimpan = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text.label('Atur PIN baru'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('pin-pemulihan-baru'),
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (value) => pin = value,
                decoration: InputDecoration(
                  labelText: teksLokal(context, 'PIN baru'),
                ),
              ),
              TextField(
                key: const Key('pin-pemulihan-konfirmasi'),
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (value) => konfirmasi = value,
                decoration: InputDecoration(
                  labelText: teksLokal(context, 'Ulangi PIN baru'),
                ),
              ),
              if (error != null) Text(error!),
            ],
          ),
          actions: [
            TextButton(
              onPressed: menyimpan
                  ? null
                  : () => Navigator.pop(dialogContext, false),
              child: const Text.label('Batal'),
            ),
            FilledButton(
              key: const Key('simpan-pin-pemulihan'),
              onPressed: menyimpan
                  ? null
                  : () async {
                      if (!RegExp(r'^\d{6}$').hasMatch(pin) ||
                          pin != konfirmasi) {
                        update(
                          () => error =
                              'PIN harus 6 angka dan konfirmasinya sama.',
                        );
                        return;
                      }
                      update(() => menyimpan = true);
                      try {
                        await _keamanan.aturPin(pin);
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, true);
                        }
                      } catch (e) {
                        if (dialogContext.mounted) {
                          update(() {
                            menyimpan = false;
                            error = 'PIN gagal disimpan: $e';
                          });
                        }
                      }
                    },
              child: const Text.label('Simpan PIN'),
            ),
          ],
        ),
      ),
    );
    if (tersimpan == true && mounted) {
      setState(() {
        _terkunci = false;
        _pinController.clear();
        _pesanError = null;
      });
    }
  }

  Future<void> _bukaDenganPin() async {
    setState(() {
      _memuatLogin = true;
      _pesanError = null;
    });
    try {
      if (await _keamanan.verifikasiPin(_pinController.text)) {
        if (!mounted) return;
        setState(() {
          _terkunci = false;
          _pinController.clear();
        });
      } else if (mounted) {
        setState(() {
          _pesanError = 'PIN salah. Coba lagi.';
          _pinController.clear();
        });
      }
    } catch (error) {
      if (mounted) setState(() => _pesanError = 'PIN gagal diperiksa: $error');
    } finally {
      if (mounted) {
        setState(() => _memuatLogin = false);
        _prosesTautanMenunggu();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final kurangiGerakan = MediaQuery.disableAnimationsOf(context);
    if (!_siap || (!kurangiGerakan && !_animasiPembuka.isCompleted)) {
      final gelap = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
      return Scaffold(
        backgroundColor: gelap
            ? const Color(0xFF081B33)
            : const Color(0xFFF3F7FB),
        body: Center(
          child: Semantics(
            label: teksLokal(context, 'Memuat aplikasi...'),
            child: ScaleTransition(
              scale: kurangiGerakan
                  ? const AlwaysStoppedAnimation(1.0)
                  : Tween<double>(begin: 0.88, end: 1).animate(_kurvaPembuka),
              child: FadeTransition(
                opacity: kurangiGerakan
                    ? const AlwaysStoppedAnimation(1.0)
                    : Tween<double>(begin: 0.7, end: 1).animate(_kurvaPembuka),
                child: Image.asset(
                  'assets/icons/app_icon.png',
                  key: const Key('logo-pembuka'),
                  width: 160,
                  height: 160,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (!_terkunci) {
      return NavigatorPopHandler<void>(
        onPopWithResult: (_) => _navigatorKey.currentState?.pop(),
        child: Navigator(
          key: _navigatorKey,
          onGenerateRoute: (settings) => MaterialPageRoute<void>(
            settings: settings,
            builder: (context) => widget.pembangunHalaman(
              _keamanan,
              _layananGoogle,
              _muatKeamanan,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: judulAppBarBerikon(
          Icons.lock_outline,
          const Text.label('Buka Catatan Keuangan'),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.lock_outline, size: 56),
                const SizedBox(height: 16),
                const Text.label(
                  'Aplikasi terkunci',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                if (_pinTersimpan) ...[
                  TextField(
                    key: const Key('pin-login'),
                    controller: _pinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _bukaDenganPin(),
                    decoration: InputDecoration(
                      labelText: teksLokal(context, 'PIN 6 angka'),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  FilledButton(
                    key: const Key('buka-dengan-pin'),
                    onPressed: _memuatLogin || _pinController.text.length != 6
                        ? null
                        : _bukaDenganPin,
                    child: const Text.label('Buka dengan PIN'),
                  ),
                  TextButton(
                    key: const Key('lupa-pin'),
                    onPressed: _memuatLogin ? null : _lupaPin,
                    child: const Text.label('Lupa PIN?'),
                  ),
                ],
                if (_memuatLogin) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],
                if (_pesanError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _pesanError!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                if (_pengaturanGagalDibaca) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('coba-baca-keamanan'),
                    onPressed: () {
                      setState(() => _siap = false);
                      _muatKeamanan(awal: true);
                    },
                    child: const Text.label('Coba lagi'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
