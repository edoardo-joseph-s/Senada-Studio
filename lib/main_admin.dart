import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'admin/admin_app.dart';
import 'admin/admin_state.dart';
import 'data/api.dart';
import 'data/login.dart';
import 'firebase_options.dart';

/// Panel admin di website:
/// `flutter run -d chrome -t lib/main_admin.dart`
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final login = FirebaseLogin();
  runApp(AdminApp(state: AdminState(Api(token: login.token), login)));
}
