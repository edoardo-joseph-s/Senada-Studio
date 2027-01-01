import 'package:material_ui/material_ui.dart';

import 'admin/admin_app.dart';
import 'admin/admin_state.dart';

/// Panel admin di website:
/// `flutter run -d chrome -t lib/main_admin.dart`
void main() => runApp(AdminApp(state: AdminState()));
