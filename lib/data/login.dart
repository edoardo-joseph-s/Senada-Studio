import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'api.dart';

/// Akun yang sedang masuk. Dipisah dari Firebase supaya bisa diganti di tes.
abstract class Login {
  /// Langsung mengabari keadaan sekarang, lalu setiap masuk atau keluar.
  Stream<void> get changes;
  String? get email;
  bool get verified;
  Future<String?> token();

  /// Membaca ulang apakah emailnya sudah diverifikasi.
  Future<void> reload();

  /// Di website, tanpa [remember] sesinya hilang begitu tabnya ditutup.
  Future<void> signIn(String email, String password, {bool remember = true});
  Future<void> signInWithGoogle();

  /// Cara masuk yang terpasang di akun ini.
  bool get hasPassword;
  bool get hasGoogle;
  Future<void> setGoogle(bool on);
  Future<void> register(String name, String email, String password);
  Future<void> sendVerification();
  Future<void> sendPasswordReset(String email);

  /// Memasukkan kata sandi lagi sebelum tindakan penting.
  Future<void> confirmPassword(String password);

  /// Pengganti [confirmPassword] buat akun tanpa kata sandi.
  Future<void> confirmGoogle();
  Future<void> signOut();
}

class FirebaseLogin implements Login {
  final _auth = FirebaseAuth.instance..setLanguageCode('id');

  User? get _user => _auth.currentUser;

  @override
  Stream<void> get changes => _auth.authStateChanges();

  @override
  String? get email => _user?.email;

  @override
  bool get verified => _user?.emailVerified ?? false;

  @override
  Future<String?> token() async => _user?.getIdToken();

  @override
  Future<void> reload() => _run(() async {
    await _user?.reload();
    // Token lama masih berisi status belum terverifikasi.
    await _user?.getIdToken(true);
  });

  @override
  Future<void> signIn(String email, String password, {bool remember = true}) =>
      _run(() async {
        if (kIsWeb) {
          await _auth.setPersistence(
            remember ? Persistence.LOCAL : Persistence.SESSION,
          );
        }
        await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      });

  /// Mengeluarkan akun yang terakhir masuk lebih lama dari [age].
  Future<void> expireAfter(Duration age) async {
    final user = await _auth.authStateChanges().first;
    final last = user?.metadata.lastSignInTime;
    if (last != null && DateTime.now().difference(last) > age) await signOut();
  }

  @override
  Future<void> signInWithGoogle() =>
      _run(() => _auth.signInWithProvider(GoogleAuthProvider()));

  bool _has(String provider) =>
      _user?.providerData.any((p) => p.providerId == provider) ?? false;

  @override
  bool get hasPassword => _has(EmailAuthProvider.PROVIDER_ID);

  @override
  bool get hasGoogle => _has(GoogleAuthProvider.PROVIDER_ID);

  @override
  Future<void> setGoogle(bool on) => _run(
    () => on
        ? _user!.linkWithProvider(GoogleAuthProvider())
        : _user!.unlink(GoogleAuthProvider.PROVIDER_ID),
  );

  @override
  Future<void> register(String name, String email, String password) =>
      _run(() async {
        final result = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        await result.user!.updateDisplayName(name);
        await result.user!.sendEmailVerification();
      });

  @override
  Future<void> sendVerification() =>
      _run(() async => _user?.sendEmailVerification());

  @override
  Future<void> sendPasswordReset(String email) => _run(() async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      // Jangan memberi tahu email mana yang terdaftar.
      if (error.code != 'user-not-found') rethrow;
    }
  });

  @override
  Future<void> confirmPassword(String password) => _run(() async {
    await _user!.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: _user!.email!, password: password),
    );
    await _user!.getIdToken(true);
  });

  @override
  Future<void> confirmGoogle() => _run(() async {
    await _user!.reauthenticateWithProvider(GoogleAuthProvider());
    await _user!.getIdToken(true);
  });

  @override
  Future<void> signOut() => _auth.signOut();

  static Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      throw ApiError(switch (error.code) {
        'wrong-password' ||
        'user-not-found' ||
        'invalid-credential' => 'Email atau kata sandi salah.',
        'email-already-in-use' => 'Email ini sudah terdaftar. Masuk aja, ya.',
        'invalid-email' => 'Email belum benar.',
        'weak-password' => 'Kata sandinya terlalu gampang ditebak.',
        'user-disabled' => 'Akun ini dinonaktifkan.',
        'too-many-requests' => 'Terlalu sering dicoba. Tunggu sebentar, ya.',
        'network-request-failed' => ApiError.offline.message,
        'operation-not-allowed' || 'configuration-not-found' =>
          'Cara masuk ini belum dinyalakan di Firebase.',
        'web-context-canceled' ||
        'web-context-cancelled' ||
        'canceled' => 'Masuk dengan Google dibatalkan.',
        'user-mismatch' => 'Pakai akun Google yang sama dengan akun ini.',
        'credential-already-in-use' =>
          'Akun Google ini sudah dipakai akun Senada yang lain.',
        _ => 'Belum berhasil (${error.code}). Coba lagi, ya.',
      });
    }
  }
}
