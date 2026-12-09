import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'db_helper.dart';
import 'google_drive_backup.dart';
import 'user_account_service.dart';

class LayananAutoBackup extends ChangeNotifier {
  LayananAutoBackup({
    required this.drive,
    required this.akun,
    DBHelper? database,
    this.debounce = const Duration(seconds: 6),
  }) : database = database ?? DBHelper();

  static const kunciPerluBackup = 'perlu_auto_backup';
  static const kunciWaktuBackup = 'waktu_auto_backup';
  static const _kunciUid = 'auto_backup_uid';
  static const _kunciAktif = 'auto_backup_aktif_';
  static const _kunciWaktuAkun = 'waktu_auto_backup_';
  static int _versiPerubahan = 0;
  static Future<void> _penandaan = Future.value();

  final LayananCadanganGoogle drive;
  final LayananAkunPengguna akun;
  final DBHelper database;
  final Duration debounce;
  Timer? _timer;
  Future<void> _antrean = Future.value();
  bool _ditutup = false;

  Future<({bool aktif, DateTime? waktu})> muatPengaturan(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final waktuTersimpan = prefs.getString('$_kunciWaktuAkun$uid');
    final waktu = waktuTersimpan == null
        ? null
        : DateTime.tryParse(waktuTersimpan);
    if (waktuTersimpan != null && waktu == null) {
      throw const FormatException('Waktu cadangan otomatis tidak valid.');
    }
    return (aktif: _aktif(prefs, uid), waktu: waktu);
  }

  bool _aktif(SharedPreferences prefs, String uid) =>
      prefs.getBool('$_kunciAktif$uid') ?? true;

  Future<void> aturAktif(String uid, bool aktif) async {
    final identitas = await akun.identitasGoogle();
    if (identitas == null || identitas.uid != uid) {
      throw StateError('Akun Google profil telah berubah.');
    }
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setBool('$_kunciAktif$uid', aktif)) {
      throw StateError('Pengaturan cadangan otomatis gagal disimpan.');
    }
    if (aktif) lanjutkanAntrean();
  }

  void _antre(Future<void> Function() tugas) {
    _antrean = _antrean.then((_) async {
      try {
        await tugas();
      } catch (error, stack) {
        debugPrint('Auto backup/restore: $error\n$stack');
      }
    });
  }

  void jadwalkanAutoBackup() {
    _versiPerubahan++;
    _timer?.cancel();
    _penandaan = _penandaan.then((_) => _tandaiPerubahan());
    if (!_ditutup) {
      _timer = Timer(debounce, () => _antre(_unggahJikaPerlu));
    }
  }

  Future<void> _tandaiPerubahan() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setBool(kunciPerluBackup, true)) {
        throw StateError('Antrean backup gagal disimpan.');
      }
      final identitas = akun.tersedia ? await akun.identitasGoogle() : null;
      final uidLama = prefs.getString(_kunciUid);
      if (identitas != null && uidLama == null) {
        if (!await prefs.setString(_kunciUid, identitas.uid)) {
          throw StateError('Identitas antrean backup gagal disimpan.');
        }
      }
    } catch (error, stack) {
      debugPrint('Antrean auto backup: $error\n$stack');
    }
  }

  Future<({String uid, String email})?> _identitas() async {
    if (!drive.tersedia || !akun.tersedia) return null;
    final identitas = await akun.identitasGoogle();
    if (identitas == null) return null;
    final email = await drive.muatAkun();
    if (email == null ||
        email.trim().toLowerCase() != identitas.email.trim().toLowerCase()) {
      return null;
    }
    await _pastikanIdentitas(identitas);
    return identitas;
  }

  Future<void> _pastikanIdentitas(
    ({String uid, String email}) identitas,
  ) async {
    final saatIni = await akun.identitasGoogle();
    final emailDrive = await drive.muatAkun();
    if (saatIni == null ||
        saatIni.uid != identitas.uid ||
        saatIni.email.trim().toLowerCase() !=
            identitas.email.trim().toLowerCase() ||
        emailDrive?.trim().toLowerCase() !=
            identitas.email.trim().toLowerCase()) {
      throw StateError('Akun Google profil atau Drive telah berubah.');
    }
  }

  Future<void> _unggahJikaPerlu() async {
    await _penandaan;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(kunciPerluBackup) != true) return;
    final identitas = await _identitas();
    if (identitas == null) return;
    if (!_aktif(prefs, identitas.uid)) return;
    final uidAntrean = prefs.getString(_kunciUid);
    if (uidAntrean != null && uidAntrean != identitas.uid) {
      throw StateError('Antrean backup milik akun Google lain.');
    }
    if (uidAntrean == null &&
        !await prefs.setString(_kunciUid, identitas.uid)) {
      throw StateError('Identitas antrean backup gagal disimpan.');
    }
    final versi = _versiPerubahan;
    await drive.buatCadangan(
      uid: identitas.uid,
      pastikanAkun: () async {
        await _pastikanIdentitas(identitas);
        if (!_aktif(await SharedPreferences.getInstance(), identitas.uid)) {
          throw StateError('Cadangan otomatis dinonaktifkan.');
        }
      },
    );
    final waktu = DateTime.now().toUtc().toIso8601String();
    if (!await prefs.setString('$_kunciWaktuAkun${identitas.uid}', waktu)) {
      throw StateError('Waktu backup akun gagal disimpan.');
    }
    if (!await prefs.setString(kunciWaktuBackup, waktu)) {
      throw StateError('Waktu backup gagal disimpan.');
    }
    if (!_ditutup) notifyListeners();
    if (versi == _versiPerubahan) {
      if (!await prefs.setBool(kunciPerluBackup, false)) {
        throw StateError('Antrean backup gagal diperbarui.');
      }
      if (!await prefs.remove(_kunciUid)) {
        throw StateError('Identitas antrean backup gagal dihapus.');
      }
    }
  }

  Future<bool> cekDanPulihkanOtomatis() {
    final hasil = Completer<bool>();
    final versi = _versiPerubahan;
    _antre(() async {
      try {
        await _penandaan;
        final prefs = await SharedPreferences.getInstance();
        if (prefs.getBool(kunciPerluBackup) == true ||
            !await database.databaseKosongUntukPemulihan() ||
            drive is! LayananPemulihanOtomatisGoogle) {
          hasil.complete(false);
          return;
        }
        final identitas = await _identitas();
        if (identitas == null || await drive.waktuCadangan() == null) {
          hasil.complete(false);
          return;
        }
        await (drive as LayananPemulihanOtomatisGoogle).pulihkanJikaKosong(
          uid: identitas.uid,
          pastikanAkun: () async {
            if (versi != _versiPerubahan) {
              throw StateError('Data lokal berubah; pemulihan dibatalkan.');
            }
            await _pastikanIdentitas(identitas);
            if (versi != _versiPerubahan) {
              throw StateError('Data lokal berubah; pemulihan dibatalkan.');
            }
          },
        );
        hasil.complete(true);
      } catch (error, stack) {
        debugPrint('Pemulihan otomatis: $error\n$stack');
        // The database may already have been restored when only the photo fails.
        hasil.complete(error is PemulihanFotoException);
      }
    });
    return hasil.future;
  }

  void lanjutkanAntrean() {
    if (!_ditutup && _timer?.isActive != true) _antre(_unggahJikaPerlu);
  }

  @override
  void dispose() {
    _ditutup = true;
    _timer?.cancel();
    super.dispose();
  }
}
