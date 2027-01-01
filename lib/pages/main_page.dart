import 'package:material_ui/material_ui.dart';

import '../widgets/app_tab_bar.dart';
import '../widgets/overlays.dart';
import 'home_page.dart';

/// Halaman dengan tab bar di bawah.
class MainPage extends StatelessWidget {
  const MainPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppTabBar(
        active: AppTab.home,
        onSelected: (tab) {
          if (tab != AppTab.home) context.comingSoon(tab.label);
        },
      ),
      body: const HomePage(),
    );
  }
}
