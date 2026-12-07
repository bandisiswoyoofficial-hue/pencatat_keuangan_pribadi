import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'app_security.dart';

const _googleServerClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
const _firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
const _firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
const _firebaseSenderId = String.fromEnvironment(
  'FIREBASE_MESSAGING_SENDER_ID',
);
const firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

Future<void> siapkanFirebaseAkun() async {
  if (Firebase.apps.isNotEmpty) return;
  if (_firebaseApiKey.isEmpty ||
      _firebaseAppId.isEmpty ||
      _firebaseSenderId.isEmpty ||
      firebaseProjectId.isEmpty) {
    throw StateError(
      'Konfigurasi Firebase belum lengkap. Ikuti petunjuk Firebase di README.',
    );
  }
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: _firebaseApiKey,
      appId: _firebaseAppId,
      messagingSenderId: _firebaseSenderId,
      projectId: firebaseProjectId,
    ),
  );
}

class ProfilPengguna {
  const ProfilPengguna({
    required this.uid,
    required this.nama,
    required this.email,
    required this.nomorTelepon,
    this.fotoUrl,
  });

  final String uid;
  final String nama;
  final String email;
  final String nomorTelepon;
  final String? fotoUrl;
}

class PenyimpananProfilLokal {
  PenyimpananProfilLokal({PenyimpananAman? penyimpanan})
    : _penyimpanan = penyimpanan ?? PenyimpananAmanPerangkat();

  static const _kunci = 'profil_pengguna_v1';
  final PenyimpananAman _penyimpanan;

  Future<String?> nomorTelepon(String uid) async {
    final tersimpan = await _penyimpanan.baca(_kunci);
    if (tersimpan == null) return null;
    final data = jsonDecode(tersimpan);
    if (data is! Map ||
        data['uid'] is! String ||
        data['nomorTelepon'] is! String) {
      throw const FormatException('Data profil lokal tidak valid.');
    }
    return data['uid'] == uid ? data['nomorTelepon'] as String : null;
  }

  Future<void> simpan(String uid, String nomorTelepon) => _penyimpanan.simpan(
    _kunci,
    jsonEncode({'uid': uid, 'nomorTelepon': nomorTelepon}),
  );

  Future<void> hapus() => _penyimpanan.hapus(_kunci);
}

abstract interface class LayananAkunPengguna {
  bool get tersedia;

  Future<ProfilPengguna?> muatProfil();
  Future<({String uid, String email})?> identitasGoogle();
  Future<ProfilPengguna?> masukDenganGoogle();
  Future<ProfilPengguna> simpanProfil({
    required String uid,
    String? nama,
    String? nomorTelepon,
  });
  Future<void> keluar();
}

Future<void> pastikanAkunGoogle(
  LayananAkunPengguna layanan,
  ProfilPengguna profil,
) async {
  final akun = await layanan.identitasGoogle();
  if (akun == null ||
      akun.uid != profil.uid ||
      akun.email.trim().toLowerCase() != profil.email.trim().toLowerCase()) {
    throw StateError('Masuk kembali dengan akun Google yang terdaftar.');
  }
}

class FirebaseAkunPengguna implements LayananAkunPengguna {
  FirebaseAkunPengguna({
    GoogleSignIn? googleSignIn,
    PenyimpananProfilLokal? penyimpananProfil,
  }) : _penyimpananProfil = penyimpananProfil ?? PenyimpananProfilLokal(),
       _googleSignIn =
           googleSignIn ??
           GoogleSignIn(
             serverClientId: _googleServerClientId.isEmpty
                 ? null
                 : _googleServerClientId,
             scopes: const ['email'],
           );

  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;
  final GoogleSignIn _googleSignIn;
  final PenyimpananProfilLokal _penyimpananProfil;

  @override
  bool get tersedia =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _siapkanFirebase() async {
    await siapkanFirebaseAkun();
    _auth ??= FirebaseAuth.instance;
    _firestore ??= FirebaseFirestore.instance;
  }

  Future<Map<String, dynamic>?> _muatDataProfil(String uid) async {
    final referensi = _firestore!.collection('users').doc(uid);
    try {
      return (await referensi.get()).data();
    } on FirebaseException catch (error) {
      if (error.code != 'unavailable') rethrow;
      return (await referensi.get(const GetOptions(source: Source.cache)))
          .data();
    }
  }

  @override
  Future<ProfilPengguna?> muatProfil() async {
    await _siapkanFirebase();
    final user = _auth!.currentUser;
    if (user == null ||
        !user.providerData.any(
          (provider) => provider.providerId == 'google.com',
        )) {
      return null;
    }
    final data = await _muatDataProfil(user.uid);
    final nomorCloud = data?['nomorTelepon'];
    final nomorLokal = await _penyimpananProfil.nomorTelepon(user.uid);
    final nomorTelepon = nomorCloud is String ? nomorCloud : nomorLokal;
    if (nomorCloud is String && nomorCloud != nomorLokal) {
      await _penyimpananProfil.simpan(user.uid, nomorCloud);
    }
    return ProfilPengguna(
      uid: user.uid,
      nama: _namaProfil(user, data),
      email: user.email ?? '',
      nomorTelepon: nomorTelepon ?? user.phoneNumber ?? '',
      fotoUrl: _fotoProfilGoogle(user),
    );
  }

  @override
  Future<({String uid, String email})?> identitasGoogle() async {
    await _siapkanFirebase();
    final user = _auth!.currentUser;
    final email = user?.email;
    if (user == null ||
        email == null ||
        email.trim().isEmpty ||
        !user.emailVerified ||
        !user.providerData.any(
          (provider) => provider.providerId == 'google.com',
        )) {
      return null;
    }
    return (uid: user.uid, email: email);
  }

  @override
  Future<ProfilPengguna?> masukDenganGoogle() async {
    await _siapkanFirebase();
    final akunGoogle = await _googleSignIn.signIn();
    if (akunGoogle == null) return null;

    final autentikasiGoogle = await akunGoogle.authentication;
    final idToken = autentikasiGoogle.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError(
        'Token Google tidak tersedia. Periksa GOOGLE_SERVER_CLIENT_ID.',
      );
    }

    final kredensial = GoogleAuthProvider.credential(
      idToken: idToken,
      accessToken: autentikasiGoogle.accessToken,
    );
    final hasil = await _auth!.signInWithCredential(kredensial);
    final user = hasil.user;
    if (user == null) {
      throw StateError('Firebase tidak mengembalikan akun pengguna.');
    }
    return _simpanIdentitasGoogle(
      user,
      namaGoogle: akunGoogle.displayName,
      fotoGoogle: akunGoogle.photoUrl,
    );
  }

  Future<ProfilPengguna> _simpanIdentitasGoogle(
    User user, {
    String? namaGoogle,
    String? fotoGoogle,
  }) async {
    final referensi = _firestore!.collection('users').doc(user.uid);
    final dokumen = await referensi.get();
    final dataLama = dokumen.data();
    final fotoUrl = _fotoProfilGoogle(user) ?? _nilaiOpsional(fotoGoogle);
    final data = <String, Object?>{
      'uid': user.uid,
      'nama': user.displayName ?? namaGoogle ?? '',
      'email': user.email ?? '',
      'fotoUrl': fotoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (!dokumen.exists) {
      data['nomorTelepon'] = user.phoneNumber ?? '';
      data['createdAt'] = FieldValue.serverTimestamp();
    }
    await referensi.set(data, SetOptions(merge: true));

    final nomorTelepon = dokumen.data()?['nomorTelepon'];
    final nomorProfil = nomorTelepon is String
        ? nomorTelepon
        : user.phoneNumber ?? '';
    await _penyimpananProfil.simpan(user.uid, nomorProfil);
    return ProfilPengguna(
      uid: user.uid,
      nama: _namaProfil(user, dataLama, namaGoogle: namaGoogle),
      email: user.email ?? '',
      nomorTelepon: nomorProfil,
      fotoUrl: fotoUrl,
    );
  }

  @override
  Future<ProfilPengguna> simpanProfil({
    required String uid,
    String? nama,
    String? nomorTelepon,
  }) async {
    final namaNormal = nama?.trim();
    final nomorNormal = nomorTelepon?.trim();
    if (namaNormal != null && namaNormal.isEmpty) {
      throw ArgumentError.value(nama, 'nama', 'Nama tidak boleh kosong.');
    }
    if (nomorNormal != null &&
        !RegExp(r'^\+?[0-9]{8,15}$').hasMatch(nomorNormal)) {
      throw ArgumentError.value(
        nomorTelepon,
        'nomorTelepon',
        'Masukkan nomor telepon 8–15 digit dengan kode negara opsional.',
      );
    }
    await _siapkanFirebase();
    final user = _auth!.currentUser;
    if (user == null ||
        user.uid != uid ||
        !user.providerData.any(
          (provider) => provider.providerId == 'google.com',
        )) {
      throw StateError('Masuk ke akun Google terlebih dahulu.');
    }
    final dataLama = await _muatDataProfil(user.uid);
    final nomorCloud = dataLama?['nomorTelepon'];
    final nomorHasil =
        nomorNormal ??
        (nomorCloud is String ? nomorCloud : null) ??
        await _penyimpananProfil.nomorTelepon(user.uid) ??
        user.phoneNumber ??
        '';
    final perubahan = <String, Object?>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (namaNormal != null) perubahan['namaKustom'] = namaNormal;
    if (nomorNormal != null) perubahan['nomorTelepon'] = nomorNormal;
    await _firestore!
        .collection('users')
        .doc(user.uid)
        .set(perubahan, SetOptions(merge: true));
    if (nomorNormal != null) {
      try {
        await _penyimpananProfil.simpan(user.uid, nomorNormal);
      } on PlatformException catch (error) {
        throw StateError(
          'Profil sudah tersimpan di cloud, tetapi cache nomor telepon '
          'gagal diperbarui: $error',
        );
      }
    }
    return ProfilPengguna(
      uid: user.uid,
      nama: namaNormal ?? _namaProfil(user, dataLama),
      email: user.email ?? '',
      nomorTelepon: nomorHasil,
      fotoUrl: _fotoProfilGoogle(user),
    );
  }

  @override
  Future<void> keluar() async {
    await _siapkanFirebase();
    await _penyimpananProfil.hapus();
    await _auth!.signOut();
    await _googleSignIn.signOut();
  }
}

String _namaProfil(
  User user,
  Map<String, dynamic>? data, {
  String? namaGoogle,
}) {
  final namaKustom = data?['namaKustom'];
  return _nilaiOpsional(namaKustom is String ? namaKustom : null) ??
      _nilaiOpsional(user.displayName) ??
      _nilaiOpsional(namaGoogle) ??
      '';
}

String? _fotoProfilGoogle(User user) {
  final fotoUser = _nilaiOpsional(user.photoURL);
  if (fotoUser != null) return fotoUser;

  for (final penyedia in user.providerData) {
    if (penyedia.providerId == 'google.com') {
      return _nilaiOpsional(penyedia.photoURL);
    }
  }
  return null;
}

String? _nilaiOpsional(String? nilai) {
  final hasil = nilai?.trim();
  return hasil == null || hasil.isEmpty ? null : hasil;
}
