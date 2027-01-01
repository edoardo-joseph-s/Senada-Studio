import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_app.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/admin/data/panel_accounts.dart';

/// Membuka panel. Dengan [role] langsung masuk, lalu membuka [path].
Future<AdminState> pumpPanel(
  WidgetTester tester, {
  PanelRole? role,
  String? path,
  AdminState? state,
  Size size = const Size(1440, 1600),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final admin = state ?? AdminState();
  if (role != null) {
    admin.signIn(panelAccounts.firstWhere((a) => a.role == role));
  }
  await tester.pumpWidget(AdminApp(key: UniqueKey(), state: admin));
  await tester.pumpAndSettle();
  if (path != null) {
    tester.state<NavigatorState>(find.byType(Navigator).first).pushNamed(path);
    await tester.pumpAndSettle();
  }
  return admin;
}
