import 'package:firebase_auth/firebase_auth.dart';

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
  Future<void> signIn(String email, String password);
  Future<void> register(String name, String email, String password);
  Future<void> sendVerification();
  Future<void> sendPasswordReset(String email);

  /// Memasukkan kata sandi lagi sebelum tindakan penting.
  Future<void> confirmPassword(String password);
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
  Future<void> signIn(String email, String password) => _run(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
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
          'Login email belum dinyalakan di Firebase.',
        _ => 'Belum berhasil (${error.code}). Coba lagi, ya.',
      });
    }
  }
}
