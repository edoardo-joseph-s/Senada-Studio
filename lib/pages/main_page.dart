import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../widgets/app_tab_bar.dart';
import '../widgets/overlays.dart';
import 'home_page.dart';
import 'orders_page.dart';

/// Halaman dengan tab bar di bawah.
class MainPage extends StatelessWidget {
  const MainPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Scaffold(
      bottomNavigationBar: AppTabBar(
        active: app.tab,
        onSelected: (tab) {
          if (tab == AppTab.home || tab == AppTab.orders) {
            app.selectTab(tab);
          } else {
            context.comingSoon(tab.label);
          }
        },
      ),
      body: app.tab == AppTab.orders ? const OrdersPage() : const HomePage(),
    );
  }
}
