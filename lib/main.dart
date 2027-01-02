import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'data/api.dart';
import 'data/login.dart';
import 'firebase_options.dart';
import 'pages/main_page.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final login = FirebaseLogin();
  runApp(SenadaApp(state: AppState(Api(token: login.token), login)));
}

class SenadaApp extends StatelessWidget {
  const SenadaApp({super.key, required this.state, this.themeMode});

  final AppState state;
  final ThemeMode? themeMode;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      notifier: state,
      child: MaterialApp(
        title: 'Senada Studio',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: const MainPage(),
      ),
    );
  }
}
