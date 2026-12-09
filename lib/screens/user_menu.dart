import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as material show Text;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

import 'about_aplikasi.dart';
import '../services/app_security.dart';
import '../services/foto_profil_lokal.dart';
import '../services/google_drive_backup.dart';
import '../widgets/ikon_judul_appbar.dart';
import '../services/layanan_auto_backup.dart';
import '../constants/localization.dart';
import 'pemulihan_pin.dart';
import 'struk_toko.dart';
import '../services/user_account_service.dart';

typedef SimpanPengaturanTampilan = Future<void> Function({
  required String bahasa,
  required String tema,
  required String ukuranTeks,
  required String jenisHuruf,
});

const kunciModeToko = 'mode_toko';

final _fotoProfilLokal = FotoProfilLokal();

class FotoProfilAkun extends StatefulWidget {
  const FotoProfilAkun({
    super.key,
    required this.layanan,
    required this.ukuran,
    required this.versi,
    this.tooltip = 'Menu pengguna',
  });

  final LayananAkunPengguna layanan;
  final double ukuran;
  final int versi;
  final String tooltip;

  @override
  State<FotoProfilAkun> createState() => _FotoProfilAkunState();
}

class _FotoProfilAkunState extends State<FotoProfilAkun> {
  ProfilPengguna? _profil;
  String? _fotoLokalPath;
  Object? _kesalahan;
  int _generasiMuat = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_muat());
  }

  @override
  void didUpdateWidget(covariant FotoProfilAkun oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.versi != widget.versi ||
        oldWidget.layanan != widget.layanan) {
      unawaited(_muat());
    }
  }

  Future<void> _muat() async {
    final generasi = ++_generasiMuat;
    final layanan = widget.layanan;
    _profil = null;
    _fotoLokalPath = null;
    _kesalahan = null;
    if (!layanan.tersedia) return;
    try {
      final profil = await layanan.muatProfil();
      if (profil != null) await pastikanAkunGoogle(layanan, profil);
      final fotoPath = profil == null
          ? null
          : await _fotoProfilLokal.muat(profil.uid);
      if (profil != null) await pastikanAkunGoogle(layanan, profil);
      if (!mounted || generasi != _generasiMuat) return;
      setState(() {
        _profil = profil;
        _fotoLokalPath = fotoPath;
        _kesalahan = null;
      });
    } catch (error) {
      if (!mounted || generasi != _generasiMuat) return;
      setState(() {
        _profil = null;
        _fotoLokalPath = null;
        _kesalahan = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider<Object>? sumberFoto = _fotoLokalPath != null
        ? FileImage(File(_fotoLokalPath!))
        : _profil?.fotoUrl == null
        ? null
        : NetworkImage(_profil!.fotoUrl!);
    final ukuranIkon = widget.ukuran * 0.55;

    return Tooltip(
      message: _kesalahan == null
          ? teksLokal(context, widget.tooltip)
          : 'Foto profil gagal dimuat: $_kesalahan',
      child: SizedBox.square(
        key: const Key('menu-pengguna-avatar'),
        dimension: widget.ukuran,
        child: ClipOval(
          child: sumberFoto == null
              ? ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Icon(Icons.person, size: ukuranIkon),
                )
              : Image(
                  image: sumberFoto,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => ColoredBox(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    child: Icon(Icons.person, size: ukuranIkon),
                  ),
                ),
        ),
      ),
    );
  }
}

class HalamanMenuPengguna extends StatefulWidget {
  const HalamanMenuPengguna({
    super.key,
    required this.keamanan,
    required this.layananGoogle,
    this.layananAkun,
    required this.perbaruiKeamanan,
    required this.muatUlangData,
    this.cekPemulihanOtomatis,
    this.jadwalkanAutoBackup,
    this.layananAutoBackup,
    required this.bahasa,
    required this.tema,
    required this.ukuranTeks,
    required this.jenisHuruf,
    required this.simpanPengaturan,
    this.modeToko = false,
    this.simpanModeToko,
  });

  final AppSecurityService keamanan;
  final LayananCadanganGoogle layananGoogle;
  final LayananAkunPengguna? layananAkun;
  final Future<void> Function() perbaruiKeamanan;
  final Future<void> Function() muatUlangData;
  final Future<void> Function()? cekPemulihanOtomatis;
  final void Function()? jadwalkanAutoBackup;
  final LayananAutoBackup? layananAutoBackup;
  final String bahasa;
  final String tema;
  final String ukuranTeks;
  final String jenisHuruf;
  final SimpanPengaturanTampilan simpanPengaturan;
  final bool modeToko;
  final Future<void> Function(bool)? simpanModeToko;

  @override
  State<HalamanMenuPengguna> createState() => _HalamanMenuPenggunaState();
}

class _HalamanMenuPenggunaState extends State<HalamanMenuPengguna>
    with WidgetsBindingObserver {
  late LayananAkunPengguna _layananAkun =
      widget.layananAkun ?? FirebaseAkunPengguna();
  int _versiFoto = 0;
  late bool _modeToko = widget.modeToko;
  bool _menyimpanModeToko = false;
  bool _mengaturStruk = false;
  bool? _otomatisBukaStruk;
  bool _menyimpanOtomatisStruk = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_muatOtomatisStruk());
  }

  Future<void> _muatOtomatisStruk() async {
    try {
      final nilai = await bacaOtomatisBukaStruk();
      if (mounted) setState(() => _otomatisBukaStruk = nilai);
    } catch (error, stack) {
      debugPrint('Gagal memuat pengaturan buka struk: $error\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text.label('Pengaturan struk otomatis gagal dimuat.'),
          ),
        );
      }
    }
  }

  Future<void> _simpanOtomatisStruk(bool nilai) async {
    setState(() => _menyimpanOtomatisStruk = true);
    try {
      await simpanOtomatisBukaStruk(nilai);
      if (mounted) setState(() => _otomatisBukaStruk = nilai);
    } catch (error, stack) {
      debugPrint('Gagal menyimpan pengaturan buka struk: $error\n$stack');
      if (mounted) {
        setState(() => _otomatisBukaStruk = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text.label('Pengaturan struk otomatis gagal disimpan.'),
          ),
        );
        await _muatOtomatisStruk();
      }
    } finally {
      if (mounted) setState(() => _menyimpanOtomatisStruk = false);
    }
  }

  @override
  void didUpdateWidget(covariant HalamanMenuPengguna oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layananAkun != widget.layananAkun) {
      _layananAkun = widget.layananAkun ?? FirebaseAkunPengguna();
      _versiFoto++;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() => _versiFoto++);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _bukaDataPengguna() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => HalamanAkunPengguna(
          layanan: _layananAkun,
          keamanan: widget.keamanan,
          layananGoogle: widget.layananGoogle,
          perbaruiKeamanan: widget.perbaruiKeamanan,
          muatUlangData: widget.muatUlangData,
          cekPemulihanOtomatis: widget.cekPemulihanOtomatis,
          jadwalkanAutoBackup: widget.jadwalkanAutoBackup,
          layananAutoBackup: widget.layananAutoBackup,
        ),
      ),
    );
    if (mounted) setState(() => _versiFoto++);
  }

  Future<void> _bukaPengaturanStruk() async {
    if (_mengaturStruk) return;
    _mengaturStruk = true;
    try {
      await tampilkanPengaturanStruk(context);
    } finally {
      _mengaturStruk = false;
    }
  }

  Widget _bingkaiMenu(Widget child) {
    final warna = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: warna.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: child,
    );
  }

  Widget _ikonMenu(IconData ikon) {
    final warna = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: warna.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(ikon, color: warna.onSecondaryContainer),
    );
  }

  Widget _kartuMenu({
    required Key key,
    required IconData ikon,
    required String judul,
    required String keterangan,
    required VoidCallback onTap,
  }) {
    final warna = Theme.of(context).colorScheme;
    return _bingkaiMenu(
      ListTile(
        key: key,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: _ikonMenu(ikon),
        title: Text.label(
          judul,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text.label(keterangan),
        trailing: Icon(Icons.chevron_right, color: warna.onSurfaceVariant),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: warna.inversePrimary,
        title: judulAppBarBerikon(
          Icons.person_outline,
          const Text.label('Pengguna'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: const EdgeInsets.only(bottom: 20),
            color: warna.primaryContainer,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: ListTile(
              key: const Key('menu-data-pengguna'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
              leading: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: warna.onPrimaryContainer.withValues(alpha: 0.3),
                  ),
                ),
                child: FotoProfilAkun(
                  layanan: _layananAkun,
                  ukuran: 52,
                  versi: _versiFoto,
                  tooltip: 'Data pengguna',
                ),
              ),
              title: Text.label(
                'Data pengguna',
                style: TextStyle(
                  color: warna.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text.label(
                'Nama, email, dan nomor telepon',
                style: TextStyle(color: warna.onPrimaryContainer),
              ),
              trailing: Icon(
                Icons.chevron_right,
                color: warna.onPrimaryContainer,
              ),
              onTap: _bukaDataPengguna,
            ),
          ),
          _kartuMenu(
            key: const Key('menu-pengaturan-tampilan'),
            ikon: Icons.palette_outlined,
            judul: 'Bahasa dan tampilan',
            keterangan: 'Bahasa, font, dan tema',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (context) => HalamanPengaturanTampilan(
                  bahasa: widget.bahasa,
                  tema: widget.tema,
                  ukuranTeks: widget.ukuranTeks,
                  jenisHuruf: widget.jenisHuruf,
                  simpanPengaturan: widget.simpanPengaturan,
                ),
              ),
            ),
          ),
          _bingkaiMenu(
            SwitchListTile(
              key: const Key('mode-toko'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              secondary: _ikonMenu(Icons.storefront_outlined),
              title: const Text.label(
                'Mode Toko',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text.label('Tampilkan tab Toko'),
              value: _modeToko,
              onChanged: _menyimpanModeToko || widget.simpanModeToko == null
                  ? null
                  : (aktif) async {
                      setState(() => _menyimpanModeToko = true);
                      try {
                        await widget.simpanModeToko!(aktif);
                        if (mounted) setState(() => _modeToko = aktif);
                      } catch (_) {
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text.label('Mode Toko gagal disimpan.'),
                            ),
                          );
                        }
                      } finally {
                        if (mounted) {
                          setState(() => _menyimpanModeToko = false);
                        }
                      }
                    },
            ),
          ),
          _kartuMenu(
            key: const Key('menu-pengaturan-struk'),
            ikon: Icons.receipt_long_outlined,
            judul: 'Atur Header Struk',
            keterangan: 'Nama, alamat, HP/WA, dan catatan kaki',
            onTap: _bukaPengaturanStruk,
          ),
          _bingkaiMenu(
            SwitchListTile(
              key: const Key('otomatis-buka-struk'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              secondary: _ikonMenu(Icons.print_outlined),
              title: const Text.label('Otomatis Buka Struk Setelah Simpan'),
              value: _otomatisBukaStruk ?? false,
              onChanged: _otomatisBukaStruk == null || _menyimpanOtomatisStruk
                  ? null
                  : _simpanOtomatisStruk,
            ),
          ),
          _kartuMenu(
            key: const Key('menu-notifikasi-transaksi'),
            ikon: Icons.notifications_active_outlined,
            judul: 'Catat transaksi dari notifikasi',
            keterangan: 'Bank dan dompet digital',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (context) => const HalamanPengaturanNotifikasi(),
              ),
            ),
          ),
          _kartuMenu(
            key: const Key('menu-about-aplikasi'),
            ikon: Icons.info_outline,
            judul: 'About Aplikasi',
            keterangan: 'Aplikasi Pencatat Keuangan Pribadi',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (context) => const HalamanAboutAplikasi(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HalamanAkunPengguna extends StatefulWidget {
  const HalamanAkunPengguna({
    super.key,
    this.layanan,
    required this.keamanan,
    required this.layananGoogle,
    required this.perbaruiKeamanan,
    required this.muatUlangData,
    this.cekPemulihanOtomatis,
    this.jadwalkanAutoBackup,
    this.layananAutoBackup,
  });

  final LayananAkunPengguna? layanan;
  final AppSecurityService keamanan;
  final LayananCadanganGoogle layananGoogle;
  final Future<void> Function() perbaruiKeamanan;
  final Future<void> Function() muatUlangData;
  final Future<void> Function()? cekPemulihanOtomatis;
  final void Function()? jadwalkanAutoBackup;
  final LayananAutoBackup? layananAutoBackup;

  @override
  State<HalamanAkunPengguna> createState() => _HalamanAkunPenggunaState();
}

class _HalamanAkunPenggunaState extends State<HalamanAkunPengguna> {
  late final LayananAkunPengguna _layanan =
      widget.layanan ?? FirebaseAkunPengguna();
  final _formKey = GlobalKey<FormState>();
  final _nomorTelepon = TextEditingController();
  final ImagePicker _pemilihFoto = ImagePicker();
  ProfilPengguna? _profil;
  String _namaDraft = '';
  String? _fotoLokalPath;
  String? _fotoDraftPath;
  bool _fotoGoogleDraft = false;
  bool _izinkanKeluar = false;
  String? _pesanError;
  bool _memuat = true;

  bool get _adaPerubahan =>
      _profil != null &&
      (_namaDraft != _profil!.nama ||
          _nomorTelepon.text.trim() != _profil!.nomorTelepon.trim() ||
          _fotoDraftPath != null ||
          _fotoGoogleDraft);

  @override
  void initState() {
    super.initState();
    unawaited(_muatProfil());
  }

  @override
  void dispose() {
    _nomorTelepon.dispose();
    super.dispose();
  }

  Future<void> _muatProfil() async {
    if (!_layanan.tersedia) {
      setState(() {
        _pesanError = 'Akun pengguna tersedia melalui Android.';
        _memuat = false;
      });
      return;
    }
    try {
      final profil = await _layanan.muatProfil();
      if (profil != null) await pastikanAkunGoogle(_layanan, profil);
      final fotoLokal = profil == null
          ? null
          : await _fotoProfilLokal.muat(profil.uid);
      if (!mounted) return;
      setState(() {
        _aturProfil(profil);
        _fotoLokalPath = fotoLokal;
        _pesanError = null;
        _memuat = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _pesanError = 'Data akun gagal dimuat: $error';
        _memuat = false;
      });
    }
  }

  void _aturProfil(ProfilPengguna? profil) {
    if (_profil?.uid != profil?.uid) _fotoLokalPath = null;
    _profil = profil;
    _namaDraft = profil?.nama ?? '';
    _nomorTelepon.text = profil?.nomorTelepon ?? '';
    _fotoDraftPath = null;
    _fotoGoogleDraft = false;
  }

  Future<void> _masuk() async {
    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      final profil = await _layanan.masukDenganGoogle();
      if (profil != null) await pastikanAkunGoogle(_layanan, profil);
      if (profil != null) await widget.cekPemulihanOtomatis?.call();
      final fotoLokal = profil == null
          ? null
          : await _fotoProfilLokal.muat(profil.uid);
      if (!mounted) return;
      setState(() {
        _aturProfil(profil);
        _fotoLokalPath = fotoLokal;
      });
    } catch (error) {
      if (mounted) setState(() => _pesanError = 'Login Google gagal: $error');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _ubahFotoProfil() async {
    final profil = _profil;
    if (profil == null) return;
    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      await pastikanAkunGoogle(_layanan, profil);
      final foto = await _pemilihFoto.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (foto == null) return;
      await FileImage(File(foto.path)).evict();
      if (mounted) {
        setState(() {
          _fotoDraftPath = foto.path;
          _fotoGoogleDraft = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _pesanError = error is MissingPluginException
              ? 'Plugin foto belum aktif. Tutup aplikasi lalu jalankan ulang dengan build Flutter terbaru.'
              : 'Foto profil gagal diubah: $error',
        );
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  void _gunakanFotoGoogle() {
    final profil = _profil;
    if (profil == null) return;
    setState(() {
      _fotoDraftPath = null;
      _fotoGoogleDraft = _fotoLokalPath != null;
      _pesanError = null;
    });
  }

  Widget _buildFotoProfil(ProfilPengguna profil, {double ukuran = 88}) {
    final fotoPath = _fotoLokalPath;
    final fotoUrl = profil.fotoUrl;
    final ImageProvider<Object>? sumberFoto = _fotoDraftPath != null
        ? FileImage(File(_fotoDraftPath!))
        : _fotoGoogleDraft
        ? (fotoUrl == null ? null : NetworkImage(fotoUrl))
        : fotoPath != null
        ? FileImage(File(fotoPath))
        : fotoUrl == null
        ? null
        : NetworkImage(fotoUrl);

    return SizedBox.square(
      key: ukuran == 88 ? const Key('foto-profil-pengguna') : null,
      dimension: ukuran,
      child: ClipOval(
        child: sumberFoto == null
            ? ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Icon(Icons.person, size: ukuran * 0.55),
              )
            : Image(
                image: sumberFoto,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Icon(Icons.person, size: ukuran * 0.55),
                ),
              ),
      ),
    );
  }

  Future<void> _ubahNama() async {
    final profil = _profil;
    if (profil == null) return;
    final formKey = GlobalKey<FormState>();
    var nama = _namaDraft;
    final namaBaru = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text.label('Ubah nama profil'),
        content: Form(
          key: formKey,
          child: TextFormField(
            key: const Key('nama-profil-pengguna'),
            initialValue: nama,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: teksLokal(context, 'Nama')),
            onChanged: (value) => nama = value,
            validator: (value) => value == null || value.trim().isEmpty
                ? teksLokal(context, 'Nama tidak boleh kosong.')
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text.label('Batal'),
          ),
          FilledButton(
            key: const Key('simpan-nama-profil'),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, nama.trim());
              }
            },
            child: const Text.label('Terapkan'),
          ),
        ],
      ),
    );
    if (!mounted || namaBaru == null) return;
    setState(() => _namaDraft = namaBaru);
  }

  Future<void> _simpanProfil() async {
    if (!_formKey.currentState!.validate()) return;
    final profilLama = _profil!;
    final nama = _namaDraft == profilLama.nama ? null : _namaDraft;
    final nomor = _nomorTelepon.text.trim();
    final nomorBerubah = nomor != profilLama.nomorTelepon.trim();
    final pathFoto = _fotoDraftPath;
    final fotoGoogle = _fotoGoogleDraft;
    final fotoLama = _fotoLokalPath;
    var profilCloudTersimpan = false;
    var fotoTersimpan = false;
    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      await pastikanAkunGoogle(_layanan, profilLama);
      var profil = profilLama;
      if (nama != null || nomorBerubah) {
        profil = await _layanan.simpanProfil(
          uid: profilLama.uid,
          nama: nama,
          nomorTelepon: nomorBerubah ? nomor : null,
        );
        profilCloudTersimpan = true;
        if (mounted) {
          setState(() {
            _profil = profil;
            _namaDraft = profil.nama;
            _nomorTelepon.text = profil.nomorTelepon;
          });
        }
      }
      var fotoBaru = fotoLama;
      if (pathFoto != null) {
        fotoBaru = await _fotoProfilLokal.simpanDariFile(
          profilLama.uid,
          pathFoto,
        );
      } else if (fotoGoogle) {
        await _fotoProfilLokal.hapusPengaturan(profilLama.uid);
        fotoBaru = null;
      }
      if (pathFoto != null || fotoGoogle) {
        widget.jadwalkanAutoBackup?.call();
      }
      if (!mounted) return;
      setState(() {
        _aturProfil(profil);
        _fotoLokalPath = fotoBaru;
      });
      fotoTersimpan = pathFoto != null || fotoGoogle;
      if ((pathFoto != null || fotoGoogle) && fotoLama != fotoBaru) {
        await _fotoProfilLokal.hapusFileLama(profilLama.uid, fotoLama);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text.label('Profil berhasil disimpan.')),
      );
    } catch (error) {
      if (mounted) {
        final pesan = fotoTersimpan
            ? 'Foto profil sudah disimpan, tetapi foto lama gagal dihapus: $error'
            : profilCloudTersimpan && (pathFoto != null || fotoGoogle)
            ? 'Nama dan nomor sudah disimpan, tetapi foto lokal gagal disimpan: $error'
            : 'Profil gagal disimpan: $error';
        setState(() => _pesanError = pesan);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(pesan)));
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<bool> _konfirmasiBuangPerubahan() async {
    if (!_adaPerubahan) return true;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text.label('Perubahan belum disimpan'),
            content: const Text.label(
              'Buang perubahan profil yang belum disimpan?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text.label('Batal'),
              ),
              TextButton(
                key: const Key('buang-perubahan-profil'),
                onPressed: () => Navigator.pop(context, true),
                child: const Text.label('Buang perubahan'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _kembaliDenganKonfirmasi() async {
    if (_memuat || !await _konfirmasiBuangPerubahan() || !mounted) return;
    setState(() => _izinkanKeluar = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _keluar() async {
    if (!await _konfirmasiBuangPerubahan() || !mounted) return;
    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      await _layanan.keluar();
      if (!mounted) return;
      setState(() => _aturProfil(null));
    } catch (error) {
      if (mounted) setState(() => _pesanError = 'Keluar gagal: $error');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profil = _profil;
    return PopScope(
      canPop: _izinkanKeluar || (!_adaPerubahan && !_memuat),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_kembaliDenganKonfirmasi());
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: judulAppBarBerikon(
            Icons.person_outline,
            const Text.label('Data pengguna'),
            ikonKustom: profil == null
                ? null
                : _buildFotoProfil(profil, ukuran: 28),
          ),
        ),
        body: ListView(
          key: const Key('daftar-data-pengguna'),
          padding: const EdgeInsets.all(16),
          children: [
            if (_profil == null)
              FilledButton.icon(
                key: const Key('login-akun-google'),
                onPressed: _memuat ? null : _masuk,
                icon: const Icon(Icons.login),
                label: const Text.label('Masuk dengan Google'),
              )
            else ...[
              Card(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _buildFotoProfil(profil!),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            key: const Key('ubah-foto-profil'),
                            onPressed: _memuat ? null : _ubahFotoProfil,
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: const Text.label('Ubah foto profil'),
                          ),
                          Text.label(
                            _fotoDraftPath != null || _fotoGoogleDraft
                                ? 'Foto akan disimpan saat menyimpan profil'
                                : 'Foto tersimpan di perangkat dan ikut backup Google Drive',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (!_fotoGoogleDraft &&
                              (_fotoDraftPath != null ||
                                  _fotoLokalPath != null))
                            TextButton(
                              key: const Key('gunakan-foto-google'),
                              onPressed: _memuat ? null : _gunakanFotoGoogle,
                              child: const Text.label('Gunakan foto Google'),
                            ),
                        ],
                      ),
                    ),
                    ListTile(
                      key: const Key('ubah-nama-profil'),
                      enabled: !_memuat,
                      onTap: _memuat ? null : _ubahNama,
                      leading: const Icon(Icons.person_outline),
                      title: const Text.label('Nama'),
                      subtitle: _namaDraft.isEmpty
                          ? const Text.label('Belum tersedia')
                          : Text(_namaDraft),
                    ),
                    ListTile(
                      leading: const Icon(Icons.email_outlined),
                      title: const Text.label('Email Google'),
                      subtitle: Text(_profil!.email),
                    ),
                  ],
                ),
              ),
              Form(
                key: _formKey,
                child: TextFormField(
                  key: const Key('nomor-telepon-pengguna'),
                  controller: _nomorTelepon,
                  enabled: !_memuat,
                  onChanged: (_) => setState(() {}),
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: teksLokal(context, 'Profil: Nomor telepon'),
                    hintText: teksLokal(context, 'Contoh: +6281234567890'),
                  ),
                  validator: (value) {
                    final nomor = value?.trim() ?? '';
                    if (nomor != _profil!.nomorTelepon.trim() &&
                        !RegExp(r'^\+?[0-9]{8,15}$').hasMatch(nomor)) {
                      return 'Masukkan nomor telepon 8–15 digit.';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('simpan-profil-pengguna'),
                onPressed: _memuat || !_adaPerubahan ? null : _simpanProfil,
                child: const Text.label('Simpan profil'),
              ),
              TextButton(
                onPressed: _memuat ? null : _keluar,
                child: const Text.label('Keluar dari akun'),
              ),
            ],
            Card(
              child: ListTile(
                key: const Key('menu-pengaturan-keamanan'),
                enabled: profil != null && !_memuat,
                leading: const Icon(Icons.security),
                title: const Text.label('Pengaturan keamanan'),
                subtitle: Text.label(
                  profil == null
                      ? 'Masuk dengan Google untuk menggunakan fitur ini.'
                      : 'PIN lokal untuk membuka aplikasi',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: profil == null || _memuat
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (context) => HalamanPengaturanKeamanan(
                            keamanan: widget.keamanan,
                            perbaruiKeamanan: widget.perbaruiKeamanan,
                            layananAkun: _layanan,
                            profil: profil,
                          ),
                        ),
                      ),
              ),
            ),
            Card(
              child: ListTile(
                key: const Key('menu-backup-google'),
                enabled: profil != null && !_memuat,
                leading: const Icon(Icons.cloud_outlined),
                title: const Text.label('Cadangan Google Drive'),
                subtitle: Text.label(
                  profil == null
                      ? 'Masuk dengan Google untuk menggunakan fitur ini.'
                      : 'Backup dan pulihkan catatan keuangan',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: profil == null || _memuat
                    ? null
                    : () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (context) => HalamanCadanganGoogle(
                              layananGoogle: widget.layananGoogle,
                              muatUlangData: widget.muatUlangData,
                              cekPemulihanOtomatis: widget.cekPemulihanOtomatis,
                              layananAutoBackup: widget.layananAutoBackup,
                              layananAkun: _layanan,
                              profil: profil,
                            ),
                          ),
                        );
                        if (!mounted) return;
                        try {
                          await pastikanAkunGoogle(_layanan, profil);
                          final foto = await _fotoProfilLokal.muat(profil.uid);
                          if (mounted) setState(() => _fotoLokalPath = foto);
                        } catch (error) {
                          if (mounted) {
                            setState(
                              () => _pesanError =
                                  'Foto profil gagal dimuat: $error',
                            );
                          }
                        }
                      },
              ),
            ),
            if (_memuat) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            if (_pesanError != null) ...[
              const SizedBox(height: 12),
              Text(
                _pesanError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class HalamanPengaturanNotifikasi extends StatefulWidget {
  const HalamanPengaturanNotifikasi({super.key});

  @override
  State<HalamanPengaturanNotifikasi> createState() =>
      _HalamanPengaturanNotifikasiState();
}

class _HalamanPengaturanNotifikasiState
    extends State<HalamanPengaturanNotifikasi>
    with WidgetsBindingObserver {
  static const _saluranNotifikasi = MethodChannel(
    'com.example.pencatat_keuangan_pribadi/notifikasi',
  );

  bool _memuat = true;
  bool _memilikiAkses = false;
  bool _aktif = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _muatStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _muatStatus();
  }

  Future<void> _muatStatus() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      if (mounted) setState(() => _memuat = false);
      return;
    }

    try {
      final hasil = await Future.wait([
        _saluranNotifikasi.invokeMethod<bool>('memilikiAksesNotifikasi'),
        _saluranNotifikasi.invokeMethod<bool>('imporNotifikasiAktif'),
      ]);
      if (!mounted) return;
      setState(() {
        _memilikiAkses = hasil[0] ?? false;
        _aktif = hasil[1] ?? false;
        _pesanError = null;
        _memuat = false;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _pesanError = 'Status akses notifikasi gagal dimuat: ${error.message}';
        _memuat = false;
      });
    }
  }

  Future<void> _ubahStatus(bool aktif) async {
    if (!aktif) {
      try {
        await _saluranNotifikasi.invokeMethod<void>('aturImporNotifikasi', {
          'aktif': false,
        });
        await _muatStatus();
      } on PlatformException catch (error) {
        if (mounted) {
          setState(() {
            _pesanError =
                'Pencatatan otomatis gagal dimatikan: ${error.message}';
          });
        }
      }
      return;
    }

    final disetujui = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text.label('Izinkan pembacaan notifikasi?'),
        content: const Text.label(
          'Android akan memberi aplikasi akses ke notifikasi. '
          'Aplikasi hanya memeriksa notifikasi yang dikenali sebagai transaksi '
          'bank atau dompet digital, memprosesnya di perangkat, dan tidak '
          'menyimpan isi notifikasi secara otomatis. Kata kunci yang Anda '
          'buat disimpan di perangkat. Catatan dibuat hanya jika nominal serta '
          'arah pemasukan/pengeluaran terdeteksi dengan jelas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text.label('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text.label('Lanjutkan'),
          ),
        ],
      ),
    );
    if (disetujui != true || !mounted) return;

    try {
      await _saluranNotifikasi.invokeMethod<void>('aturImporNotifikasi', {
        'aktif': true,
      });
      final memilikiAkses =
          await _saluranNotifikasi.invokeMethod<bool>(
            'memilikiAksesNotifikasi',
          ) ??
          false;
      if (!memilikiAkses) {
        await _saluranNotifikasi.invokeMethod<void>(
          'bukaPengaturanAksesNotifikasi',
        );
      }
      await _muatStatus();
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _pesanError = 'Pengaturan notifikasi gagal dibuka: ${error.message}';
      });
    }
  }

  Future<void> _bukaInfoAplikasi() async {
    try {
      await _saluranNotifikasi.invokeMethod<void>('bukaInfoAplikasi');
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _pesanError = 'Info aplikasi gagal dibuka: ${error.message}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final didukung = defaultTargetPlatform == TargetPlatform.android;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: judulAppBarBerikon(
          Icons.notifications_active_outlined,
          const Text.label('Catat dari notifikasi'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text.label(
                    'Transaksi bank dan dompet digital',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  const Text.label(
                    'Pembacaan berjalan di perangkat. Isi notifikasi tidak '
                    'disimpan secara otomatis atau dikirim. Hanya notifikasi '
                    'yang dikenali dengan nominal dan arah transaksi yang jelas '
                    'akan dicatat; periksa kembali transaksi yang terdeteksi.',
                  ),
                  const SizedBox(height: 8),
                  if (!didukung)
                    const Text.label('Fitur ini hanya tersedia pada Android.')
                  else if (_memuat)
                    const Center(child: CircularProgressIndicator())
                  else
                    SwitchListTile(
                      key: const Key('aktifkan-baca-notifikasi'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text.label('Aktifkan pencatatan otomatis'),
                      subtitle: Text(
                        _memilikiAkses
                            ? 'Akses notifikasi Android sudah diberikan.'
                            : 'Aktifkan akses notifikasi Android untuk melanjutkan.',
                      ),
                      value: _aktif,
                      onChanged: _ubahStatus,
                    ),
                  if (didukung && !_memuat && !_memilikiAkses) ...[
                    const SizedBox(height: 8),
                    const Text.label(
                      'Jika izin notifikasi tidak bisa dipilih atau tampil '
                      '"Pengaturan dibatasi", buka Info aplikasi, tekan menu '
                      'titik tiga (⋮), pilih "Izinkan pengaturan terbatas", '
                      'lalu kembali dan aktifkan akses notifikasi.',
                    ),
                    TextButton.icon(
                      key: const Key('buka-info-aplikasi'),
                      onPressed: _bukaInfoAplikasi,
                      icon: const Icon(Icons.settings_applications_outlined),
                      label: const Text.label('Buka Info aplikasi'),
                    ),
                  ],
                  if (_pesanError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _pesanError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (didukung)
            Card(
              child: ListTile(
                key: const Key('menu-aturan-notifikasi'),
                leading: const Icon(Icons.rule_outlined),
                title: const Text.label('Aturan notifikasi'),
                subtitle: const Text.label(
                  'Atur package dan kata kunci transaksi',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (context) => const _HalamanAturanNotifikasi(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AturanNotifikasi {
  const _AturanNotifikasi({
    required this.id,
    required this.packageName,
    required this.keyword,
    required this.direction,
  });

  final String id;
  final String packageName;
  final String keyword;
  final String direction;

  factory _AturanNotifikasi.fromMessage(Object? value) {
    if (value is! Map) {
      throw const FormatException('Data aturan notifikasi tidak valid.');
    }
    final id = value['id'];
    final packageName = value['packageName'];
    final keyword = value['keyword'];
    final direction = value['direction'];
    if (id is! String ||
        packageName is! String ||
        keyword is! String ||
        direction is! String ||
        id.isEmpty ||
        packageName.isEmpty ||
        keyword.isEmpty ||
        !{'pemasukan', 'pengeluaran'}.contains(direction)) {
      throw const FormatException('Data aturan notifikasi tidak valid.');
    }
    return _AturanNotifikasi(
      id: id,
      packageName: packageName,
      keyword: keyword,
      direction: direction,
    );
  }
}

class _HalamanAturanNotifikasi extends StatefulWidget {
  const _HalamanAturanNotifikasi();

  @override
  State<_HalamanAturanNotifikasi> createState() =>
      _HalamanAturanNotifikasiState();
}

class _HalamanAturanNotifikasiState extends State<_HalamanAturanNotifikasi> {
  static const _saluran = MethodChannel(
    'com.example.pencatat_keuangan_pribadi/notifikasi',
  );
  List<_AturanNotifikasi> _aturan = [];
  bool _memuat = true;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _jalankan('ambilAturanNotifikasi');
  }

  Future<void> _jalankan(String metode, [Map<String, String>? args]) async {
    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      final hasil = await _saluran.invokeListMethod<Object?>(metode, args);
      if (hasil == null) {
        throw const FormatException('Data aturan notifikasi tidak valid.');
      }
      final aturan = hasil.map(_AturanNotifikasi.fromMessage).toList();
      if (!mounted) return;
      setState(() => _aturan = aturan);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _pesanError =
              error.message ?? 'Aturan notifikasi gagal diproses.',
        );
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _pesanError = error.message);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _ubahAtauTambah([_AturanNotifikasi? aturan]) async {
    final data = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _FormAturanNotifikasi(aturan: aturan),
    );
    if (data != null && mounted) {
      if (aturan == null) {
        await _jalankan('tambahAturanNotifikasi', data);
      } else {
        await _jalankan('ubahAturanNotifikasi', {...data, 'id': aturan.id});
      }
    }
  }

  Future<void> _hapus(_AturanNotifikasi aturan) async {
    final disetujui = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text.label('Hapus aturan notifikasi?'),
        content: const Text.label(
          'Transaksi yang sudah dicatat tidak akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text.label('Batal'),
          ),
          TextButton(
            key: const Key('konfirmasi-hapus-aturan-notifikasi'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text.label('Hapus'),
          ),
        ],
      ),
    );
    if (disetujui == true && mounted) {
      await _jalankan('hapusAturanNotifikasi', {'id': aturan.id});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: judulAppBarBerikon(
          Icons.rule_outlined,
          const Text.label('Aturan notifikasi'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text.label(
            'Pilih aplikasi atau masukkan package, lalu gunakan kata kunci yang selalu muncul. '
            'Nominal harus tercantum sebagai Rp atau IDR. Jangan masukkan '
            'nomor rekening, nama, OTP, atau informasi pribadi ke kata kunci.',
          ),
          const SizedBox(height: 8),
          const Text.label(
            'Aturan diterapkan pada notifikasi baru. Jika aturan cocok dengan '
            'jenis yang berbeda atau nominal tidak jelas, transaksi tidak dicatat.',
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('tambah-aturan-notifikasi'),
            onPressed: _memuat ? null : () => _ubahAtauTambah(),
            icon: const Icon(Icons.add),
            label: const Text.label('Tambah aturan'),
          ),
          if (_pesanError != null) ...[
            const SizedBox(height: 8),
            Text(
              _pesanError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            TextButton(
              onPressed: _memuat
                  ? null
                  : () => _jalankan('ambilAturanNotifikasi'),
              child: const Text.label('Coba lagi'),
            ),
          ],
          if (_memuat)
            const Center(child: CircularProgressIndicator())
          else if (_aturan.isEmpty && _pesanError == null)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text.label('Belum ada aturan notifikasi.'),
            )
          else
            for (final aturan in _aturan)
              Card(
                child: ListTile(
                  key: ValueKey('aturan-notifikasi-${aturan.id}'),
                  title: Text(
                    aturan.keyword,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${teksLokal(context, aturan.direction == 'pemasukan' ? 'Pemasukan' : 'Pengeluaran')}\n'
                    '${aturan.packageName}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                  onTap: _memuat ? null : () => _ubahAtauTambah(aturan),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: ValueKey('ubah-aturan-notifikasi-${aturan.id}'),
                        tooltip: teksLokal(context, 'Ubah aturan'),
                        onPressed: _memuat
                            ? null
                            : () => _ubahAtauTambah(aturan),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        key: ValueKey('hapus-aturan-notifikasi-${aturan.id}'),
                        tooltip: teksLokal(context, 'Hapus aturan'),
                        onPressed: _memuat ? null : () => _hapus(aturan),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _FormAturanNotifikasi extends StatefulWidget {
  const _FormAturanNotifikasi({this.aturan});

  final _AturanNotifikasi? aturan;

  @override
  State<_FormAturanNotifikasi> createState() => _FormAturanNotifikasiState();
}

class _FormAturanNotifikasiState extends State<_FormAturanNotifikasi> {
  final _form = GlobalKey<FormState>();
  final _package = TextEditingController();
  final _keyword = TextEditingController();
  String? _direction;
  String? _namaAplikasi;

  @override
  void initState() {
    super.initState();
    final aturan = widget.aturan;
    if (aturan != null) {
      _package.text = aturan.packageName;
      _keyword.text = aturan.keyword;
      _direction = aturan.direction;
    }
  }

  Future<void> _pilihAplikasi() async {
    final aplikasi = await Navigator.push<_AplikasiTerpasang>(
      context,
      MaterialPageRoute(builder: (context) => const _HalamanPilihAplikasi()),
    );
    if (aplikasi == null || !mounted) return;
    setState(() {
      _package.text = aplikasi.packageName;
      _namaAplikasi = aplikasi.nama;
    });
  }

  @override
  void dispose() {
    _package.dispose();
    _keyword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text.label(
                widget.aturan == null
                    ? 'Tambah aturan notifikasi'
                    : 'Ubah aturan notifikasi',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('pilih-aplikasi-notifikasi'),
                onPressed: _pilihAplikasi,
                icon: const Icon(Icons.apps),
                label: const Text.label('Pilih aplikasi terpasang'),
              ),
              if (_namaAplikasi != null)
                material.Text(
                  _namaAplikasi!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('package-aturan-notifikasi'),
                controller: _package,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (_) => setState(() => _namaAplikasi = null),
                decoration: InputDecoration(
                  labelText: teksLokal(context, 'Package aplikasi'),
                  hintText: teksLokal(context, 'id.co.bri.brimo'),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  final packageName = value?.trim() ?? '';
                  if (!RegExp(
                    r'^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$',
                  ).hasMatch(packageName)) {
                    return teksLokal(
                      context,
                      'Masukkan nama package yang valid.',
                    );
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('kata-kunci-aturan-notifikasi'),
                controller: _keyword,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: teksLokal(context, 'Kata kunci notifikasi'),
                  hintText: teksLokal(context, 'Contoh: masuk ke rekening'),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? teksLokal(context, 'Masukkan kata kunci.')
                    : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: const Key('jenis-aturan-notifikasi'),
                initialValue: _direction,
                decoration: InputDecoration(
                  labelText: teksLokal(context, 'Jenis transaksi'),
                  border: const OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'pemasukan',
                    child: Text.label('Pemasukan'),
                  ),
                  DropdownMenuItem(
                    value: 'pengeluaran',
                    child: Text.label('Pengeluaran'),
                  ),
                ],
                onChanged: (value) => setState(() => _direction = value),
                validator: (value) => value == null
                    ? teksLokal(context, 'Pilih jenis transaksi.')
                    : null,
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('simpan-aturan-notifikasi'),
                onPressed: () {
                  if (!_form.currentState!.validate()) return;
                  Navigator.pop(context, {
                    'packageName': _package.text.trim(),
                    'keyword': _keyword.text.trim(),
                    'direction': _direction!,
                  });
                },
                child: const Text.label('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AplikasiTerpasang {
  const _AplikasiTerpasang(this.nama, this.packageName, this.keuangan);

  final String nama;
  final String packageName;
  final bool keuangan;

  factory _AplikasiTerpasang.fromMessage(Object? value) {
    if (value is! Map ||
        value['nama'] is! String ||
        value['packageName'] is! String ||
        value['keuangan'] is! bool ||
        (value['packageName'] as String).isEmpty) {
      throw const FormatException('Data aplikasi tidak valid.');
    }
    return _AplikasiTerpasang(
      value['nama'] as String,
      value['packageName'] as String,
      value['keuangan'] as bool,
    );
  }
}

class _HalamanPilihAplikasi extends StatefulWidget {
  const _HalamanPilihAplikasi();

  @override
  State<_HalamanPilihAplikasi> createState() => _HalamanPilihAplikasiState();
}

class _HalamanPilihAplikasiState extends State<_HalamanPilihAplikasi> {
  List<_AplikasiTerpasang> _aplikasi = [];
  String _pencarian = '';
  String? _error;
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _error = null;
    });
    try {
      final hasil = await _HalamanAturanNotifikasiState._saluran
          .invokeListMethod<Object?>('ambilAplikasiTerpasang');
      if (hasil == null) {
        throw const FormatException('Data aplikasi tidak valid.');
      }
      final aplikasi = hasil.map(_AplikasiTerpasang.fromMessage).toList();
      aplikasi.sort((a, b) {
        if (a.keuangan != b.keuangan) return a.keuangan ? -1 : 1;
        final nama = a.nama.toLowerCase().compareTo(b.nama.toLowerCase());
        return nama != 0 ? nama : a.packageName.compareTo(b.packageName);
      });
      if (mounted) setState(() => _aplikasi = aplikasi);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _error = error.message ?? 'Daftar aplikasi gagal dimuat.',
        );
      }
    } on MissingPluginException {
      if (mounted) setState(() => _error = 'Daftar aplikasi gagal dimuat.');
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pencarian = _pencarian.trim().toLowerCase();
    final hasil = _aplikasi
        .where(
          (item) =>
              item.nama.toLowerCase().contains(pencarian) ||
              item.packageName.toLowerCase().contains(pencarian),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: judulAppBarBerikon(
          Icons.apps_outlined,
          const Text.label('Pilih aplikasi'),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              key: const Key('cari-aplikasi-notifikasi'),
              onChanged: (value) => setState(() => _pencarian = value),
              decoration: InputDecoration(
                labelText: teksLokal(context, 'Cari nama atau package'),
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          if (_memuat)
            const CircularProgressIndicator()
          else if (_error != null) ...[
            Text(_error!),
            TextButton(onPressed: _muat, child: const Text.label('Coba lagi')),
          ] else if (hasil.isEmpty)
            const Text.label('Aplikasi tidak ditemukan.')
          else
            Expanded(
              child: ListView.builder(
                itemCount: hasil.length,
                itemBuilder: (context, index) {
                  final item = hasil[index];
                  final judul =
                      index == 0 || hasil[index - 1].keuangan != item.keuangan;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (judul)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: Text(
                            item.keuangan
                                ? 'Kemungkinan aplikasi keuangan'
                                : 'Aplikasi lainnya',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ListTile(
                        key: ValueKey(
                          'aplikasi-notifikasi-${item.packageName}',
                        ),
                        title: material.Text(
                          item.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: material.Text(
                          item.packageName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => Navigator.pop(context, item),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class HalamanPengaturanTampilan extends StatefulWidget {
  const HalamanPengaturanTampilan({
    super.key,
    required this.bahasa,
    required this.tema,
    required this.ukuranTeks,
    required this.jenisHuruf,
    required this.simpanPengaturan,
  });

  final String bahasa;
  final String tema;
  final String ukuranTeks;
  final String jenisHuruf;
  final SimpanPengaturanTampilan simpanPengaturan;

  @override
  State<HalamanPengaturanTampilan> createState() =>
      _HalamanPengaturanTampilanState();
}

class _HalamanPengaturanTampilanState extends State<HalamanPengaturanTampilan> {
  late String _bahasa = widget.bahasa;
  late String _tema = widget.tema;
  late String _ukuranTeks = widget.ukuranTeks;
  late String _jenisHuruf = widget.jenisHuruf;
  bool _menyimpan = false;
  String? _pesanError;

  Future<void> _simpan({
    String? bahasa,
    String? tema,
    String? ukuranTeks,
    String? jenisHuruf,
  }) async {
    final bahasaLama = _bahasa;
    final temaLama = _tema;
    final ukuranTeksLama = _ukuranTeks;
    final jenisHurufLama = _jenisHuruf;
    final bahasaBaru = bahasa ?? _bahasa;
    final temaBaru = tema ?? _tema;
    final ukuranTeksBaru = ukuranTeks ?? _ukuranTeks;
    final jenisHurufBaru = jenisHuruf ?? _jenisHuruf;
    setState(() {
      _bahasa = bahasaBaru;
      _tema = temaBaru;
      _ukuranTeks = ukuranTeksBaru;
      _jenisHuruf = jenisHurufBaru;
      _menyimpan = true;
      _pesanError = null;
    });
    try {
      await widget.simpanPengaturan(
        bahasa: bahasaBaru,
        tema: temaBaru,
        ukuranTeks: ukuranTeksBaru,
        jenisHuruf: jenisHurufBaru,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _bahasa = bahasaLama;
        _tema = temaLama;
        _ukuranTeks = ukuranTeksLama;
        _jenisHuruf = jenisHurufLama;
        _pesanError = 'Pengaturan gagal disimpan: $error';
      });
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: judulAppBarBerikon(
          Icons.display_settings_outlined,
          const Text.label('Pengaturan tampilan dan bahasa'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            key: const Key('pilih-bahasa'),
            initialValue: _bahasa,
            decoration: InputDecoration(
              labelText: teksLokal(context, 'Bahasa'),
            ),
            items: const [
              DropdownMenuItem(
                value: 'id',
                child: Text.label('Bahasa Indonesia'),
              ),
              DropdownMenuItem(value: 'en', child: Text.label('English')),
            ],
            onChanged: _menyimpan
                ? null
                : (value) {
                    if (value != null) _simpan(bahasa: value);
                  },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: const Key('pilih-ukuran-teks'),
            initialValue: _ukuranTeks,
            decoration: InputDecoration(
              labelText: teksLokal(context, 'Ukuran teks'),
            ),
            items: const [
              DropdownMenuItem(value: 'small', child: Text.label('Kecil')),
              DropdownMenuItem(value: 'normal', child: Text.label('Normal')),
              DropdownMenuItem(value: 'large', child: Text.label('Besar')),
            ],
            onChanged: _menyimpan
                ? null
                : (value) {
                    if (value != null) _simpan(ukuranTeks: value);
                  },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: const Key('pilih-jenis-huruf'),
            initialValue: _jenisHuruf,
            decoration: InputDecoration(
              labelText: teksLokal(context, 'Jenis huruf'),
            ),
            items: const [
              DropdownMenuItem(value: 'default', child: Text.label('Bawaan')),
              DropdownMenuItem(value: 'serif', child: Text.label('Serif')),
              DropdownMenuItem(
                value: 'monospace',
                child: Text.label('Monospace'),
              ),
              DropdownMenuItem(value: 'lato', child: Text('Lato')),
              DropdownMenuItem(
                value: 'roboto-condensed',
                child: Text('Roboto Condensed'),
              ),
            ],
            onChanged: _menyimpan
                ? null
                : (value) {
                    if (value != null) _simpan(jenisHuruf: value);
                  },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: const Key('pilih-tema'),
            initialValue: _tema,
            decoration: InputDecoration(labelText: teksLokal(context, 'Tema')),
            items: const [
              DropdownMenuItem(
                value: 'system',
                child: Text.label('Ikuti sistem'),
              ),
              DropdownMenuItem(value: 'light', child: Text.label('Terang')),
              DropdownMenuItem(value: 'dark', child: Text.label('Gelap')),
            ],
            onChanged: _menyimpan
                ? null
                : (value) {
                    if (value != null) _simpan(tema: value);
                  },
          ),
          if (_menyimpan) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
          ],
          if (_pesanError != null) ...[
            const SizedBox(height: 16),
            Text(
              _pesanError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

class HalamanPengaturanKeamanan extends StatefulWidget {
  const HalamanPengaturanKeamanan({
    super.key,
    required this.keamanan,
    required this.perbaruiKeamanan,
    required this.layananAkun,
    required this.profil,
  });

  final AppSecurityService keamanan;
  final Future<void> Function() perbaruiKeamanan;
  final LayananAkunPengguna layananAkun;
  final ProfilPengguna profil;

  @override
  State<HalamanPengaturanKeamanan> createState() =>
      _HalamanPengaturanKeamananState();
}

class _HalamanPengaturanKeamananState extends State<HalamanPengaturanKeamanan> {
  bool? _pinTersimpan;
  String? _emailPemulihan;
  bool _memuatPemulihan = false;
  String? _pesanError;

  Future<void> _pastikanAkunUntukPin() async {
    await pastikanAkunGoogle(widget.layananAkun, widget.profil);
    final pemulihan = await widget.keamanan.akunPemulihan;
    if (pemulihan != null &&
        (pemulihan.uid != widget.profil.uid ||
            pemulihan.email.trim().toLowerCase() !=
                widget.profil.email.trim().toLowerCase())) {
      throw StateError(
        'Akun pemulihan berbeda. Hubungkan akun Google profil terlebih dahulu.',
      );
    }
  }

  @override
  void initState() {
    super.initState();
    unawaited(_muatPengaturan());
  }

  Future<void> _muatPengaturan() async {
    try {
      final pinTersimpan = await widget.keamanan.pinTersimpan;
      final akunPemulihan = await widget.keamanan.akunPemulihan;
      if (!mounted) return;
      setState(() {
        _pinTersimpan = pinTersimpan;
        _emailPemulihan = akunPemulihan?.email;
        _pesanError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _pesanError = 'Pengaturan keamanan gagal dimuat: $error');
    }
  }

  Future<void> _hubungkanPemulihan() async {
    setState(() {
      _memuatPemulihan = true;
      _pesanError = null;
    });
    try {
      final layanan = PemulihanPin(widget.keamanan);
      if (!layanan.tersedia) {
        throw StateError('Pemulihan PIN tersedia melalui Android.');
      }
      await pastikanAkunGoogle(widget.layananAkun, widget.profil);
      if (await layanan.daftarkan(
        uidDiharapkan: widget.profil.uid,
        emailDiharapkan: widget.profil.email,
      )) {
        await pastikanAkunGoogle(widget.layananAkun, widget.profil);
        await _muatPengaturan();
        if (mounted) _tampilkanPesan('Akun pemulihan berhasil dihubungkan.');
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _pesanError = 'Akun pemulihan gagal dihubungkan: $error',
        );
      }
    } finally {
      if (mounted) setState(() => _memuatPemulihan = false);
    }
  }

  Future<void> _aturPin() async {
    try {
      await _pastikanAkunUntukPin();
    } catch (error) {
      if (mounted) setState(() => _pesanError = 'Akun gagal diperiksa: $error');
      return;
    }
    if (!mounted) return;
    var pin = '';
    var konfirmasiPin = '';
    String? pesanDialog;
    final tersimpan = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text.label(
            _pinTersimpan == true ? 'Ubah PIN' : 'Atur PIN aplikasi',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('pin-setting-input'),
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
                key: const Key('pin-confirm-input'),
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (value) => konfirmasiPin = value,
                decoration: InputDecoration(
                  labelText: teksLokal(context, 'Ulangi PIN baru'),
                ),
              ),
              if (pesanDialog != null)
                Text(
                  pesanDialog!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text.label('Batal'),
            ),
            FilledButton(
              key: const Key('simpan-pin'),
              onPressed: () async {
                if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
                  setDialogState(
                    () => pesanDialog = 'PIN harus terdiri dari 6 angka.',
                  );
                  return;
                }
                if (pin != konfirmasiPin) {
                  setDialogState(
                    () => pesanDialog = 'Konfirmasi PIN tidak sama.',
                  );
                  return;
                }
                try {
                  await _pastikanAkunUntukPin();
                  await widget.keamanan.aturPin(pin);
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (error) {
                  setDialogState(
                    () => pesanDialog = 'PIN gagal disimpan: $error',
                  );
                }
              },
              child: const Text.label('Simpan PIN'),
            ),
          ],
        ),
      ),
    );
    if (tersimpan == true) {
      await _muatPengaturan();
      await widget.perbaruiKeamanan();
      if (mounted) _tampilkanPesan('PIN aplikasi berhasil disimpan.');
    }
  }

  Future<void> _hapusPin() async {
    try {
      await pastikanAkunGoogle(widget.layananAkun, widget.profil);
    } catch (error) {
      if (mounted) setState(() => _pesanError = 'Akun gagal diperiksa: $error');
      return;
    }
    if (!mounted) return;
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text.label('Hapus PIN?'),
        content: Text.label(
          'Aplikasi tidak lagi terkunci setelah PIN dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text.label('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text.label('Hapus PIN'),
          ),
        ],
      ),
    );
    if (konfirmasi != true) return;

    try {
      await pastikanAkunGoogle(widget.layananAkun, widget.profil);
      await widget.keamanan.hapusPin();
      await _muatPengaturan();
      await widget.perbaruiKeamanan();
      if (mounted) _tampilkanPesan('PIN aplikasi telah dihapus.');
    } catch (error) {
      if (mounted) setState(() => _pesanError = 'PIN gagal dihapus: $error');
    }
  }

  void _tampilkanPesan(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  @override
  Widget build(BuildContext context) {
    final pinTersimpan = _pinTersimpan;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: judulAppBarBerikon(
          Icons.security_outlined,
          const Text.label('Pengaturan keamanan'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.pin_outlined),
              title: Text.label(
                pinTersimpan == true
                    ? 'PIN aplikasi aktif'
                    : 'PIN aplikasi nonaktif',
              ),
              subtitle: const Text.label(
                'PIN 6 angka disimpan secara aman di perangkat.',
              ),
              trailing: pinTersimpan == null
                  ? const CircularProgressIndicator()
                  : null,
            ),
          ),
          if (pinTersimpan != null)
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  key: const Key('atur-pin'),
                  onPressed: _aturPin,
                  child: Text.label(pinTersimpan ? 'Ubah PIN' : 'Atur PIN'),
                ),
                if (pinTersimpan)
                  TextButton(
                    key: const Key('hapus-pin'),
                    onPressed: _hapusPin,
                    child: const Text.label('Hapus PIN'),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.mark_email_read_outlined),
              title: const Text.label('Akun pemulihan PIN'),
              subtitle: _emailPemulihan == null
                  ? const Text.label(
                      'Hubungkan akun Google sebelum Anda lupa PIN.',
                    )
                  : Text(_emailPemulihan!),
              trailing: TextButton(
                key: const Key('hubungkan-pemulihan-pin'),
                onPressed: _memuatPemulihan ? null : _hubungkanPemulihan,
                child: Text.label(
                  _emailPemulihan == null ? 'Hubungkan' : 'Ubah',
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const ListTile(
            leading: Icon(Icons.lock_clock_outlined),
            title: Text.label('Kunci otomatis'),
            subtitle: Text.label(
              'Aplikasi terkunci setiap kali kembali setelah berpindah ke aplikasi lain.',
            ),
          ),
          if (_pesanError != null)
            Text(
              _pesanError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    );
  }
}

class HalamanCadanganGoogle extends StatefulWidget {
  const HalamanCadanganGoogle({
    super.key,
    required this.layananGoogle,
    required this.muatUlangData,
    required this.layananAkun,
    required this.profil,
    this.cekPemulihanOtomatis,
    this.layananAutoBackup,
  });

  final LayananCadanganGoogle layananGoogle;
  final Future<void> Function() muatUlangData;
  final LayananAkunPengguna layananAkun;
  final ProfilPengguna profil;
  final Future<void> Function()? cekPemulihanOtomatis;
  final LayananAutoBackup? layananAutoBackup;

  @override
  State<HalamanCadanganGoogle> createState() => _HalamanCadanganGoogleState();
}

class _HalamanCadanganGoogleState extends State<HalamanCadanganGoogle> {
  late final LayananAutoBackup _autoBackup =
      widget.layananAutoBackup ??
      LayananAutoBackup(drive: widget.layananGoogle, akun: widget.layananAkun);
  String? _emailGoogle;
  DateTime? _waktuBackup;
  DateTime? _waktuAutoBackup;
  String? _pesanError;
  String? _pesanErrorPengaturan;
  bool _memuat = false;
  bool _memuatPengaturan = true;
  bool _pengaturanTersedia = false;
  bool _mengubahPengaturan = false;
  bool _autoBackupAktif = true;

  bool _akunDriveSesuai(String? email) =>
      email != null &&
      email.trim().toLowerCase() == widget.profil.email.trim().toLowerCase();

  Future<void> _pastikanAkunCadangan() async {
    await pastikanAkunGoogle(widget.layananAkun, widget.profil);
    final email = await widget.layananGoogle.muatAkun();
    if (!_akunDriveSesuai(email)) {
      throw StateError('Akun Drive harus sama dengan akun Google profil.');
    }
    await pastikanAkunGoogle(widget.layananAkun, widget.profil);
  }

  @override
  void initState() {
    super.initState();
    _autoBackup.addListener(_perbaruiPengaturan);
    unawaited(_muatPengaturan());
    if (widget.layananGoogle.tersedia) {
      _memuat = true;
      unawaited(_muatAkun());
    }
  }

  @override
  void dispose() {
    _autoBackup.removeListener(_perbaruiPengaturan);
    if (widget.layananAutoBackup == null) _autoBackup.dispose();
    super.dispose();
  }

  void _perbaruiPengaturan() {
    unawaited(_muatPengaturan());
  }

  Future<void> _muatPengaturan() async {
    try {
      final pengaturan = await _autoBackup.muatPengaturan(widget.profil.uid);
      if (!mounted) return;
      setState(() {
        _autoBackupAktif = pengaturan.aktif;
        _waktuAutoBackup = pengaturan.waktu;
        _memuatPengaturan = false;
        _pengaturanTersedia = true;
        _pesanErrorPengaturan = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _memuatPengaturan = false;
        _pengaturanTersedia = false;
        _pesanErrorPengaturan =
            '${teksLokal(context, 'Pengaturan cadangan otomatis gagal dimuat.')}: $error';
      });
    }
  }

  Future<void> _ubahAutoBackup(bool aktif) async {
    setState(() {
      _mengubahPengaturan = true;
      _pesanErrorPengaturan = null;
    });
    try {
      await _pastikanAkunCadangan();
      await _autoBackup.aturAktif(widget.profil.uid, aktif);
      await _muatPengaturan();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _pesanErrorPengaturan =
            '${teksLokal(context, 'Pengaturan cadangan otomatis gagal disimpan.')}: $error';
      });
    } finally {
      if (mounted) setState(() => _mengubahPengaturan = false);
    }
  }

  Future<void> _muatAkun() async {
    try {
      await pastikanAkunGoogle(widget.layananAkun, widget.profil);
      final email = await widget.layananGoogle.muatAkun();
      if (mounted) setState(() => _emailGoogle = email);
      if (email != null && !_akunDriveSesuai(email)) {
        throw StateError('Akun Drive harus sama dengan akun Google profil.');
      }
      if (email != null) {
        await pastikanAkunGoogle(widget.layananAkun, widget.profil);
      }
      final waktu = email == null
          ? null
          : await widget.layananGoogle.waktuCadangan();
      if (!mounted) return;
      setState(() {
        _emailGoogle = email;
        _waktuBackup = waktu;
        _pesanError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _pesanError = 'Google Drive: $error');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _masukGoogle() async {
    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      await pastikanAkunGoogle(widget.layananAkun, widget.profil);
      final email = await widget.layananGoogle.masuk();
      if (email == null) return;
      if (mounted) setState(() => _emailGoogle = email);
      if (!_akunDriveSesuai(email)) {
        throw StateError('Akun Drive harus sama dengan akun Google profil.');
      }
      await pastikanAkunGoogle(widget.layananAkun, widget.profil);
      await widget.cekPemulihanOtomatis?.call();
      final waktu = await widget.layananGoogle.waktuCadangan();
      if (!mounted) return;
      setState(() {
        _emailGoogle = email;
        _waktuBackup = waktu;
      });
    } catch (error) {
      if (mounted) setState(() => _pesanError = 'Login Google gagal: $error');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _keluarGoogle() async {
    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      await widget.layananGoogle.keluar();
      if (!mounted) return;
      setState(() {
        _emailGoogle = null;
        _waktuBackup = null;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _pesanError = 'Keluar dari Google gagal: $error');
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _buatCadangan() async {
    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    var tersimpan = false;
    try {
      await _pastikanAkunCadangan();
      await widget.layananGoogle.buatCadangan(
        uid: widget.profil.uid,
        pastikanAkun: _pastikanAkunCadangan,
      );
      tersimpan = true;
      await _pastikanAkunCadangan();
      final waktu = await widget.layananGoogle.waktuCadangan();
      if (!mounted) return;
      setState(() => _waktuBackup = waktu ?? DateTime.now());
      _tampilkanPesan('Backup berhasil disimpan ke Google Drive.');
    } catch (error) {
      if (mounted) {
        setState(
          () => _pesanError = tersimpan
              ? 'Backup berhasil disimpan, tetapi waktu backup gagal dimuat: $error'
              : 'Backup gagal: $error',
        );
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _pulihkanCadangan() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text.label('Pulihkan backup?'),
        content: const Text.label(
          'Catatan akan diganti dengan isi backup. Foto profil juga akan diganti jika tersedia di backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text.label('Batal'),
          ),
          FilledButton(
            key: const Key('confirm-restore-google'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text.label('Pulihkan'),
          ),
        ],
      ),
    );
    if (konfirmasi != true || !mounted) return;

    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      await _pastikanAkunCadangan();
      await widget.layananGoogle.pulihkanCadangan(
        uid: widget.profil.uid,
        pastikanAkun: _pastikanAkunCadangan,
      );
      await widget.muatUlangData();
      if (mounted) {
        _tampilkanPesan('Data dari Google Drive berhasil dipulihkan.');
      }
    } on PemulihanFotoException catch (error) {
      try {
        await widget.muatUlangData();
        if (mounted) setState(() => _pesanError = 'Pemulihan gagal: $error');
      } catch (refreshError) {
        if (mounted) {
          setState(
            () => _pesanError =
                'Pemulihan gagal: $error; data gagal diperbarui: $refreshError',
          );
        }
      }
    } catch (error) {
      if (mounted) setState(() => _pesanError = 'Pemulihan gagal: $error');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  void _tampilkanPesan(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  @override
  Widget build(BuildContext context) {
    final formatterTanggal = DateFormat(
      'dd MMM yyyy, HH:mm',
      Localizations.localeOf(context).languageCode,
    );
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: judulAppBarBerikon(
          Icons.cloud_upload_outlined,
          const Text.label('Cadangan Google Drive'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!widget.layananGoogle.tersedia)
            const Card(
              child: ListTile(
                leading: Icon(Icons.info_outline),
                title: Text.label(
                  'Cadangan Google Drive tersedia melalui Android.',
                ),
              ),
            )
          else if (_emailGoogle == null)
            FilledButton.icon(
              key: const Key('login-google'),
              onPressed: _memuat ? null : _masukGoogle,
              icon: const Icon(Icons.login),
              label: const Text.label('Hubungkan akun Google'),
            )
          else ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: Text(_emailGoogle!),
                subtitle: _waktuBackup == null
                    ? const Text.label('Belum ada backup di akun Drive ini.')
                    : Text(
                        'Backup terakhir: ${formatterTanggal.format(_waktuBackup!.toLocal())}',
                      ),
                trailing: _memuat
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
              ),
            ),
            SwitchListTile(
              key: const Key('auto-backup-switch'),
              title: const Text.label('Cadangan otomatis'),
              subtitle: _waktuAutoBackup == null
                  ? const Text.label('Belum ada cadangan otomatis.')
                  : Text(
                      '${teksLokal(context, 'Cadangan otomatis terakhir')}: '
                      '${formatterTanggal.format(_waktuAutoBackup!.toLocal())}',
                    ),
              value: _autoBackupAktif,
              onChanged:
                  _memuat ||
                      _memuatPengaturan ||
                      !_pengaturanTersedia ||
                      _mengubahPengaturan ||
                      !_akunDriveSesuai(_emailGoogle)
                  ? null
                  : _ubahAutoBackup,
            ),
            FilledButton.icon(
              key: const Key('backup-google'),
              onPressed: _memuat || !_akunDriveSesuai(_emailGoogle)
                  ? null
                  : _buatCadangan,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text.label('Backup sekarang'),
            ),
            OutlinedButton.icon(
              key: const Key('restore-google'),
              onPressed:
                  _memuat ||
                      !_akunDriveSesuai(_emailGoogle) ||
                      _waktuBackup == null
                  ? null
                  : _pulihkanCadangan,
              icon: const Icon(Icons.cloud_download_outlined),
              label: const Text.label('Pulihkan'),
            ),
            TextButton(
              onPressed: _memuat ? null : _keluarGoogle,
              child: const Text.label('Keluar dari akun Google'),
            ),
            const Text.label(
              'Backup disimpan tersembunyi khusus aplikasi. Pulihkan akan mengganti semua catatan lokal.',
            ),
          ],
          if (_memuat) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_pesanError != null) ...[
            const SizedBox(height: 12),
            Text(
              _pesanError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (_pesanErrorPengaturan != null) ...[
            const SizedBox(height: 12),
            Text(
              _pesanErrorPengaturan!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}
