import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import 'db_helper.dart';
import 'foto_profil_lokal.dart';

abstract interface class LayananCadanganGoogle {
  bool get tersedia;

  Future<String?> muatAkun();
  Future<String?> masuk();
  Future<void> keluar();
  Future<DateTime?> waktuCadangan();
  Future<void> buatCadangan({
    required String uid,
    required Future<void> Function() pastikanAkun,
  });
  Future<void> pulihkanCadangan({
    required String uid,
    required Future<void> Function() pastikanAkun,
  });
}

abstract interface class LayananPemulihanOtomatisGoogle {
  Future<void> pulihkanJikaKosong({
    required String uid,
    required Future<void> Function() pastikanAkun,
  });
}

class PemulihanFotoException implements Exception {
  PemulihanFotoException(this.penyebab);
  final Object penyebab;

  @override
  String toString() =>
      'Data sudah dipulihkan, tetapi pemulihan foto belum selesai: $penyebab';
}

class DataCadanganDenganFoto {
  DataCadanganDenganFoto(this._dbHelper, {FotoProfilLokal? foto})
    : _foto = foto ?? FotoProfilLokal();

  final DBHelper _dbHelper;
  final FotoProfilLokal _foto;

  Future<String> buat(String uid) async {
    final data = jsonDecode(await _dbHelper.buatDataCadangan());
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Format cadangan tidak didukung.');
    }
    final foto = await _foto.bacaUntukCadangan(uid);
    if (foto != null) await _validasiGambar(foto);
    data['foto_profil'] = {
      'uid': uid,
      'data': foto == null ? null : base64Encode(foto),
    };
    return jsonEncode(data);
  }

  Future<void> pulihkan(
    String isi,
    String uid, {
    required Future<void> Function() pastikanAkun,
    bool hanyaJikaKosong = false,
  }) async {
    final data = jsonDecode(isi);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Format cadangan tidak didukung.');
    }
    final adaFoto = data.containsKey('foto_profil');
    Uint8List? bytes;
    if (adaFoto) {
      final foto = data['foto_profil'];
      if (foto is! Map<String, dynamic> ||
          foto['uid'] != uid ||
          !foto.containsKey('data') ||
          (foto['data'] != null && foto['data'] is! String)) {
        throw const FormatException(
          'Data foto profil pada cadangan tidak valid atau milik akun lain.',
        );
      }
      final encoded = foto['data'] as String?;
      if (encoded != null) {
        if (encoded.length > ((FotoProfilLokal.ukuranMaksimum + 2) ~/ 3) * 4) {
          throw const FormatException(
            'Foto profil pada cadangan terlalu besar.',
          );
        }
        bytes = base64Decode(encoded);
        if (bytes.isEmpty || bytes.length > FotoProfilLokal.ukuranMaksimum) {
          throw const FormatException(
            'Ukuran foto profil pada cadangan tidak valid.',
          );
        }
        await _validasiGambar(bytes);
      }
    }
    await pastikanAkun();
    await _dbHelper.pulihkanDataCadangan(isi, hanyaJikaKosong: hanyaJikaKosong);
    if (!adaFoto) return;
    try {
      await pastikanAkun();
      final fotoLama = await _foto.muat(uid);
      if (bytes == null) {
        await _foto.hapusPengaturan(uid);
      } else {
        await _foto.simpanBytes(uid, bytes);
      }
      await _foto.hapusFileLama(uid, fotoLama);
    } catch (error) {
      throw PemulihanFotoException(error);
    }
  }

  Future<void> _validasiGambar(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 1024,
        targetHeight: 1024,
        allowUpscaling: false,
      );
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
    } on Exception catch (error) {
      throw FormatException('Foto profil pada cadangan tidak valid: $error');
    }
  }
}

class GoogleDriveBackupService
    implements LayananCadanganGoogle, LayananPemulihanOtomatisGoogle {
  static const _serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  GoogleDriveBackupService({DBHelper? dbHelper, GoogleSignIn? googleSignIn})
    : _dataCadangan = DataCadanganDenganFoto(dbHelper ?? DBHelper()),
      _googleSignIn =
          googleSignIn ??
          GoogleSignIn(
            serverClientId: _serverClientId.isEmpty ? null : _serverClientId,
            scopes: const [
              'email',
              'https://www.googleapis.com/auth/drive.appdata',
            ],
          );

  static const _namaFileCadangan = 'pencatat-keuangan-backup.json';

  final DataCadanganDenganFoto _dataCadangan;
  final GoogleSignIn _googleSignIn;
  http.Client? _client;
  GoogleSignInAccount? _akun;
  Future<void> _operasi = Future.value();

  Future<void> _jalankan(Future<void> Function() tugas) {
    final berikutnya = _operasi.then((_) => tugas());
    _operasi = berikutnya.then<void>(
      (_) {},
      onError: (Object _, StackTrace stack) {},
    );
    return berikutnya;
  }

  @override
  bool get tersedia =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<String?> muatAkun() async {
    _akun = await _googleSignIn.signInSilently();
    return _akun?.email;
  }

  @override
  Future<String?> masuk() async {
    _akun = await _googleSignIn.signIn();
    return _akun?.email;
  }

  @override
  Future<void> keluar() async {
    await _googleSignIn.signOut();
    _akun = null;
  }

  Future<Map<String, String>> _headers() async {
    final akun = _akun;
    if (akun == null) {
      throw StateError('Masuk ke akun Google terlebih dahulu.');
    }

    final authentication = await akun.authentication;
    final accessToken = authentication.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw StateError(
        'Token Google tidak tersedia. Silakan masuk kembali ke akun Google.',
      );
    }
    return {'Authorization': 'Bearer $accessToken'};
  }

  Future<http.Response> _kirim(
    String method,
    Uri uri, {
    required Map<String, String> headers,
    String? body,
    List<int>? bodyBytes,
  }) async {
    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) request.body = body;
    if (bodyBytes != null) {
      request.bodyBytes = bodyBytes;
    }
    final streamedResponse = await (_client ??= http.Client()).send(request);
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Permintaan Google Drive gagal (HTTP ${response.statusCode}).',
      );
    }
    return response;
  }

  Future<Map<String, dynamic>?> _cariFile(Map<String, String> headers) async {
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'q': "name = '$_namaFileCadangan' and trashed = false",
      'spaces': 'appDataFolder',
      'fields': 'files(id,modifiedTime)',
      'pageSize': '1',
    });
    final response = await _kirim('GET', uri, headers: headers);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['files'] is! List) {
      throw const FormatException(
        'Respons daftar backup dari Drive tidak valid.',
      );
    }
    final files = decoded['files'] as List;
    if (files.isEmpty) return null;
    final file = files.first;
    if (file is! Map<String, dynamic> || file['id'] is! String) {
      throw const FormatException('Informasi backup di Drive tidak valid.');
    }
    return file;
  }

  @override
  Future<DateTime?> waktuCadangan() async {
    final file = await _cariFile(await _headers());
    if (file == null) return null;
    final waktu = file['modifiedTime'];
    final hasil = waktu is String ? DateTime.tryParse(waktu) : null;
    if (hasil == null) {
      throw const FormatException('Waktu backup di Drive tidak valid.');
    }
    return hasil;
  }

  @override
  Future<void> buatCadangan({
    required String uid,
    required Future<void> Function() pastikanAkun,
  }) => _jalankan(() => _buatCadangan(uid, pastikanAkun));

  Future<void> _buatCadangan(
    String uid,
    Future<void> Function() pastikanAkun,
  ) async {
    final headers = await _headers();
    final data = await _dataCadangan.buat(uid);
    final file = await _cariFile(headers);
    await pastikanAkun();

    if (file != null) {
      await _kirim(
        'PATCH',
        Uri.https(
          'www.googleapis.com',
          '/upload/drive/v3/files/${file['id']}',
          {'uploadType': 'media'},
        ),
        headers: {
          ...headers,
          'Content-Type': 'application/json; charset=utf-8',
        },
        body: data,
      );
      return;
    }

    const boundary = 'pencatat-keuangan-drive-boundary';
    final metadata = jsonEncode({
      'name': _namaFileCadangan,
      'parents': ['appDataFolder'],
      'mimeType': 'application/json',
    });
    final multipartBody = [
      '--$boundary',
      'Content-Type: application/json; charset=UTF-8',
      '',
      metadata,
      '--$boundary',
      'Content-Type: application/json; charset=UTF-8',
      '',
      data,
      '--$boundary--',
      '',
    ].join('\r\n');
    await _kirim(
      'POST',
      Uri.https('www.googleapis.com', '/upload/drive/v3/files', {
        'uploadType': 'multipart',
        'fields': 'id',
      }),
      headers: {
        ...headers,
        'Content-Type': 'multipart/related; boundary=$boundary',
      },
      bodyBytes: utf8.encode(multipartBody),
    );
  }

  @override
  Future<void> pulihkanCadangan({
    required String uid,
    required Future<void> Function() pastikanAkun,
  }) => _jalankan(() => _pulihkan(uid, pastikanAkun, hanyaJikaKosong: false));

  @override
  Future<void> pulihkanJikaKosong({
    required String uid,
    required Future<void> Function() pastikanAkun,
  }) => _jalankan(() => _pulihkan(uid, pastikanAkun, hanyaJikaKosong: true));

  Future<void> _pulihkan(
    String uid,
    Future<void> Function() pastikanAkun, {
    required bool hanyaJikaKosong,
  }) async {
    final headers = await _headers();
    final file = await _cariFile(headers);
    if (file == null) {
      throw StateError('Backup belum ditemukan di Google Drive.');
    }

    final uri = Uri.https(
      'www.googleapis.com',
      '/drive/v3/files/${file['id']}',
      {'alt': 'media'},
    );
    final response = await _kirim('GET', uri, headers: headers);
    await _dataCadangan.pulihkan(
      response.body,
      uid,
      pastikanAkun: pastikanAkun,
      hanyaJikaKosong: hanyaJikaKosong,
    );
  }
}
