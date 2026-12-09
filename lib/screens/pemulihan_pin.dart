import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../services/app_security.dart';
import '../services/user_account_service.dart';

abstract interface class LayananPemulihanPin {
  bool get tersedia;
  Future<bool> daftarkan({required String uidDiharapkan, required String emailDiharapkan});
  Future<bool> verifikasiGoogle();
  Future<void> kirimTautan();
  Future<bool> verifikasiTautan(Uri uri);
}

class PemulihanPin implements LayananPemulihanPin {
  PemulihanPin(this.keamanan)
    : _google = GoogleSignIn(
        serverClientId: _clientId.isEmpty ? null : _clientId,
        scopes: const ['email'],
      );

  static const _clientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
  final AppSecurityService keamanan;
  final GoogleSignIn _google;

  @override
  bool get tersedia =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<({String uid, String email})?> _masukGoogle({
    String? emailDiharapkan,
  }) async {
    await siapkanFirebaseAkun();
    final akun = await _google.signIn();
    if (akun == null) return null;
    if (emailDiharapkan != null &&
        akun.email.trim().toLowerCase() != emailDiharapkan.trim().toLowerCase()) {
      throw StateError('Akun Google tidak sama dengan akun yang terdaftar.');
    }
    final token = await akun.authentication;
    if (token.idToken == null || token.idToken!.isEmpty) {
      throw StateError('Token Google tidak tersedia.');
    }
    final hasil = await FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(
        idToken: token.idToken,
        accessToken: token.accessToken,
      ),
    );
    final user = hasil.user;
    if (user == null || user.email == null || !user.emailVerified) {
      throw StateError('Email akun Google belum terverifikasi.');
    }
    return (uid: user.uid, email: user.email!.toLowerCase());
  }

  @override
  Future<bool> daftarkan({required String uidDiharapkan, required String emailDiharapkan}) async {
    final akun = await _masukGoogle(emailDiharapkan: emailDiharapkan);
    if (akun == null) return false;
    if (akun.uid != uidDiharapkan) {
      throw StateError('Akun Google tidak sama dengan akun yang terdaftar.');
    }
    await keamanan.simpanAkunPemulihan(uid: akun.uid, email: akun.email);
    return true;
  }

  @override
  Future<bool> verifikasiGoogle() async {
    final terdaftar = await keamanan.akunPemulihan;
    if (terdaftar == null) throw StateError('Akun pemulihan belum didaftarkan.');
    final akun = await _masukGoogle(emailDiharapkan: terdaftar.email);
    if (akun == null) return false;
    if (akun.uid != terdaftar.uid || akun.email != terdaftar.email) {
      throw StateError('Akun Google tidak sama dengan akun pemulihan.');
    }
    return true;
  }

  @override
  Future<void> kirimTautan() async {
    final akun = await keamanan.akunPemulihan;
    if (akun == null) throw StateError('Akun pemulihan belum didaftarkan.');
    await siapkanFirebaseAkun();
    await keamanan.aturPermintaanPemulihan(true);
    try {
      await FirebaseAuth.instance.sendSignInLinkToEmail(
        email: akun.email,
        actionCodeSettings: ActionCodeSettings(
          url: 'https://$firebaseProjectId.firebaseapp.com',
          handleCodeInApp: true,
          androidPackageName: 'com.sah_project_one',
          androidInstallApp: false,
        ),
      );
    } catch (_) {
      await keamanan.aturPermintaanPemulihan(false);
      rethrow;
    }
  }

  @override
  Future<bool> verifikasiTautan(Uri uri) async {
    if (!await keamanan.permintaanPemulihanMenunggu) return false;
    final akun = await keamanan.akunPemulihan;
    if (akun == null) throw StateError('Akun pemulihan belum didaftarkan.');
    await siapkanFirebaseAkun();
    final auth = FirebaseAuth.instance;
    final tautan = uri.toString();
    if (!auth.isSignInWithEmailLink(tautan)) return false;
    final hasil = await auth.signInWithEmailLink(email: akun.email, emailLink: tautan);
    final user = hasil.user;
    if (user == null ||
        user.uid != akun.uid ||
        user.email?.toLowerCase() != akun.email ||
        !user.emailVerified) {
      throw StateError('Tautan tidak sesuai dengan akun pemulihan.');
    }
    await keamanan.aturPermintaanPemulihan(false);
    return true;
  }
}
