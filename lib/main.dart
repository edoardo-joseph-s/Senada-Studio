import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'data/api.dart';
import 'data/login.dart';
import 'data/push.dart';
import 'firebase_options.dart';
import 'models/studio.dart';
import 'pages/main_page.dart';
import 'pages/notifications_page.dart';
import 'pages/studio_detail_page.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final login = FirebaseLogin();
  final state = AppState(Api(token: login.token), login);
  final navigator = GlobalKey<NavigatorState>();
  startPush(state, navigator);
  runApp(SenadaApp(state: state, navigatorKey: navigator));
}

/// Tujuan dari tautan studio (`senada://buka/studio/<id>`) dan notifikasi.
Route<void> _route(RouteSettings settings) {
  final path = Uri.tryParse(settings.name ?? '')?.pathSegments;
  return MaterialPageRoute(
    settings: settings,
    builder: (_) => switch (path) {
      ['studio', final id] => StudioDetailPage(Studio(id: id, name: '')),
      ['notifikasi'] => const NotificationsPage(),
      _ => const MainPage(),
    },
  );
}

class SenadaApp extends StatelessWidget {
  const SenadaApp({
    super.key,
    required this.state,
    this.themeMode,
    this.navigatorKey,
  });

  final AppState state;
  final ThemeMode? themeMode;
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      notifier: state,
      child: MaterialApp(
        title: 'Senada Studio',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        navigatorKey: navigatorKey,
        onGenerateRoute: _route,
        // Tautan yang membuka aplikasi tetap punya Beranda di belakangnya.
        onGenerateInitialRoutes: (name) => [
          _route(const RouteSettings(name: '/')),
          if (Uri.tryParse(name)?.pathSegments.isNotEmpty ?? false)
            _route(RouteSettings(name: name)),
        ],
      ),
    );
  }
}
