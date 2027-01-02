import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../state/app_state.dart';

/// Notifikasi yang tetap muncul waktu aplikasinya tertutup. Selama terbuka,
/// kabarnya sudah tampil lewat update langsung.
void startPush(AppState app, GlobalKey<NavigatorState> navigator) {
  if (kIsWeb) return;
  final messaging = FirebaseMessaging.instance;
  String? owner;

  Future<void> save(String id) async {
    if (!app.signedIn) return;
    await app.api.send('PUT', '/akun/perangkat', {'id': id});
  }

  Future<void> sync() async {
    final email = app.login.email;
    if (email == owner || email != null && !app.signedIn) return;
    owner = email;
    try {
      if (email == null) {
        // Akun yang sudah keluar tidak boleh mengirim kabar ke ponsel ini lagi.
        await messaging.unregister();
      } else {
        await messaging.requestPermission();
        await messaging.register();
      }
    } on FirebaseException catch (error) {
      debugPrint('Push: $error');
    }
  }

  void open(RemoteMessage _) =>
      navigator.currentState?.pushNamed('/notifikasi');

  messaging.onRegistered.listen((id) => save(id).ignore());
  app.addListener(sync);
  FirebaseMessaging.onMessageOpenedApp.listen(open);
  messaging.getInitialMessage().then((message) {
    if (message != null) open(message);
  });
}
