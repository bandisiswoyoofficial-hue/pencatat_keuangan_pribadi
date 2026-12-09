import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FotoProfilLokal {
  static const ukuranMaksimum = 5 * 1024 * 1024;

  String _kunci(String uid) =>
      'foto_profil_${base64Url.encode(utf8.encode(uid))}';

  Future<String?> muat(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    final fotoPath = preferences.getString(_kunci(uid));
    if (fotoPath == null) return null;
    if (await File(fotoPath).exists()) return fotoPath;
    if (!await preferences.remove(_kunci(uid))) {
      throw StateError('Lokasi foto profil tidak dapat dihapus.');
    }
    return null;
  }

  Future<Uint8List?> bacaUntukCadangan(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    final fotoPath = preferences.getString(_kunci(uid));
    if (fotoPath == null) return null;
    final file = File(fotoPath);
    if (!await file.exists()) {
      throw StateError('File foto profil tidak ditemukan.');
    }
    final ukuran = await file.length();
    _validasiUkuran(ukuran);
    final bytes = await file.readAsBytes();
    _validasiUkuran(bytes.length);
    return bytes;
  }

  Future<String> simpanDariFile(String uid, String sumber) async {
    final foto = File(sumber);
    if (!await foto.exists()) {
      throw StateError('File foto profil tidak ditemukan.');
    }
    _validasiUkuran(await foto.length());
    final bytes = await foto.readAsBytes();
    return simpanBytes(uid, bytes, ekstensi: path.extension(sumber));
  }

  Future<String> simpanBytes(
    String uid,
    Uint8List bytes, {
    String ekstensi = '.img',
  }) async {
    _validasiUkuran(bytes.length);
    final dokumen = await getApplicationDocumentsDirectory();
    final direktori = Directory(path.join(dokumen.path, 'foto_profil'));
    await direktori.create(recursive: true);
    final namaAkun = base64Url.encode(utf8.encode(uid));
    final ekstensiAman = RegExp(r'^\.[a-zA-Z0-9]{1,8}$').hasMatch(ekstensi)
        ? ekstensi
        : '.img';
    final tujuan = File(
      path.join(
        direktori.path,
        '$namaAkun-${DateTime.now().microsecondsSinceEpoch}$ekstensiAman',
      ),
    );
    var tersimpan = false;
    var dibuat = false;
    try {
      if (await tujuan.exists()) {
        throw StateError('Nama file foto profil sudah digunakan.');
      }
      dibuat = true;
      await tujuan.writeAsBytes(bytes, flush: true);
      final preferences = await SharedPreferences.getInstance();
      tersimpan = await preferences.setString(_kunci(uid), tujuan.path);
      if (!tersimpan) throw StateError('Lokasi foto profil gagal disimpan.');
    } finally {
      if (dibuat && !tersimpan && await tujuan.exists()) await tujuan.delete();
    }
    return tujuan.path;
  }

  Future<void> hapusPengaturan(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.remove(_kunci(uid))) {
      throw StateError('Foto lokal gagal dihapus dari pengaturan.');
    }
  }

  Future<void> hapusFileLama(String uid, String? fotoPath) async {
    if (fotoPath == null) return;
    final dokumen = await getApplicationDocumentsDirectory();
    final direktori = path.join(dokumen.path, 'foto_profil');
    final namaAkun = base64Url.encode(utf8.encode(uid));
    final nama = path.basename(fotoPath);
    if (path.equals(path.dirname(fotoPath), direktori) &&
        (nama.startsWith('$namaAkun-') || nama.startsWith('$namaAkun.')) &&
        await File(fotoPath).exists()) {
      await File(fotoPath).delete();
    }
  }

  void _validasiUkuran(int ukuran) {
    if (ukuran == 0 || ukuran > ukuranMaksimum) {
      throw StateError('Ukuran foto harus lebih dari 0 dan maksimal 5 MB.');
    }
  }
}
