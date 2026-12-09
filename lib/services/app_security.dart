import 'dart:convert';
import 'dart:math';

import 'package:cryptography/dart.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

typedef PenghitungHashPin = Future<List<int>> Function(
  String pin,
  List<int> salt,
  int iterations,
);

abstract interface class PenyimpananAman {
  Future<String?> baca(String kunci);
  Future<void> simpan(String kunci, String nilai);
  Future<void> hapus(String kunci);
}

class PenyimpananAmanPerangkat implements PenyimpananAman {
  PenyimpananAmanPerangkat()
    : _storage = FlutterSecureStorage(
        aOptions: const AndroidOptions(encryptedSharedPreferences: true),
      );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> baca(String kunci) => _storage.read(key: kunci);

  @override
  Future<void> simpan(String kunci, String nilai) =>
      _storage.write(key: kunci, value: nilai);

  @override
  Future<void> hapus(String kunci) => _storage.delete(key: kunci);
}

class AppSecurityService {
  AppSecurityService({
    PenyimpananAman? penyimpanan,
    this.iterations = _jumlahIterasi,
    PenghitungHashPin? penghitungHashPin,
  }) : _penyimpanan = penyimpanan ?? PenyimpananAmanPerangkat(),
       _penghitungHashPin = penghitungHashPin ?? _hitungHashPinDiIsolate;

  static const _kunciPin = 'kunci_aplikasi_pin_v1';
  static const _kunciAkunGoogle = 'kunci_aplikasi_google_email';
  static const _kunciPemulihan = 'kunci_aplikasi_pemulihan_v1';
  static const _kunciPermintaanPemulihan = 'kunci_aplikasi_pemulihan_menunggu';
  static const _jumlahIterasi = 120000;

  final PenyimpananAman _penyimpanan;
  final int iterations;
  final PenghitungHashPin _penghitungHashPin;

  Future<bool> get pinTersimpan async =>
      await _penyimpanan.baca(_kunciPin) != null;

  Future<String?> get emailGoogleDiizinkan async =>
      _penyimpanan.baca(_kunciAkunGoogle);

  Future<void> aturPin(String pin) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      throw ArgumentError.value(pin, 'pin', 'PIN harus terdiri dari 6 angka.');
    }

    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final hash = await _hashPin(pin, salt);
    await aturPermintaanPemulihan(false);
    await _penyimpanan.simpan(
      _kunciPin,
      jsonEncode({'salt': base64Encode(salt), 'hash': base64Encode(hash)}),
    );
  }

  Future<bool> verifikasiPin(String pin) async {
    final tersimpan = await _penyimpanan.baca(_kunciPin);
    if (tersimpan == null) return false;

    final data = jsonDecode(tersimpan);
    if (data is! Map<String, dynamic> ||
        data['salt'] is! String ||
        data['hash'] is! String) {
      throw const FormatException('Data PIN tersimpan tidak valid.');
    }

    final salt = base64Decode(data['salt'] as String);
    final hashTersimpan = base64Decode(data['hash'] as String);
    final hashMasukan = await _hashPin(pin, salt);
    return _samaDenganWaktuKonstan(hashTersimpan, hashMasukan);
  }

  Future<void> hapusPin() async {
    await aturPermintaanPemulihan(false);
    await _penyimpanan.hapus(_kunciPin);
  }

  Future<({String uid, String email})?> get akunPemulihan async {
    final tersimpan = await _penyimpanan.baca(_kunciPemulihan);
    if (tersimpan == null) return null;
    final data = jsonDecode(tersimpan);
    if (data is! Map ||
        data['uid'] is! String ||
        (data['uid'] as String).isEmpty ||
        data['email'] is! String ||
        (data['email'] as String).isEmpty) {
      throw const FormatException('Data akun pemulihan tidak valid.');
    }
    return (uid: data['uid'] as String, email: data['email'] as String);
  }

  Future<void> simpanAkunPemulihan({
    required String uid,
    required String email,
  }) async {
    if (uid.isEmpty || email.trim().isEmpty) {
      throw ArgumentError('Akun pemulihan tidak valid.');
    }
    await _penyimpanan.hapus(_kunciPermintaanPemulihan);
    await _penyimpanan.simpan(
      _kunciPemulihan,
      jsonEncode({'uid': uid, 'email': email.trim().toLowerCase()}),
    );
  }

  Future<void> aturPermintaanPemulihan(bool menunggu) async {
    if (menunggu) {
      await _penyimpanan.simpan(_kunciPermintaanPemulihan, '1');
    } else {
      await _penyimpanan.hapus(_kunciPermintaanPemulihan);
    }
  }

  Future<bool> get permintaanPemulihanMenunggu async =>
      await _penyimpanan.baca(_kunciPermintaanPemulihan) == '1';

  Future<void> izinkanAkunGoogle(String email) async {
    final emailNormal = email.trim().toLowerCase();
    if (emailNormal.isEmpty || !emailNormal.contains('@')) {
      throw ArgumentError.value(email, 'email', 'Akun Google tidak valid.');
    }
    await _penyimpanan.simpan(_kunciAkunGoogle, emailNormal);
  }

  Future<void> hapusAkunGoogleDiizinkan() =>
      _penyimpanan.hapus(_kunciAkunGoogle);

  Future<bool> akunGoogleDiizinkan(String email) async {
    final emailTersimpan = await emailGoogleDiizinkan;
    return emailTersimpan != null &&
        emailTersimpan == email.trim().toLowerCase();
  }

  Future<List<int>> _hashPin(String pin, List<int> salt) async {
    return _penghitungHashPin(pin, salt, iterations);
  }

  bool _samaDenganWaktuKonstan(List<int> pertama, List<int> kedua) {
    if (pertama.length != kedua.length) return false;
    var perbedaan = 0;
    for (var index = 0; index < pertama.length; index++) {
      perbedaan |= pertama[index] ^ kedua[index];
    }
    return perbedaan == 0;
  }
}

Future<List<int>> _hitungHashPinDiIsolate(
  String pin,
  List<int> salt,
  int iterations,
) async {
  return compute(_hitungHashPin, [pin, salt, iterations]);
}

Future<List<int>> _hitungHashPin(List<Object> argumen) async {
  final pin = argumen[0] as String;
  final salt = argumen[1] as List<int>;
  final iterations = argumen[2] as int;
  final pbkdf2 = DartPbkdf2(
    macAlgorithm: DartHmac(const DartSha256()),
    iterations: iterations,
    bits: 256,
  );
  final hash = await pbkdf2.deriveKeyFromPassword(password: pin, nonce: salt);
  return hash.extractBytes();
}
