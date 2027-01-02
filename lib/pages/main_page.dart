import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../widgets/app_tab_bar.dart';
import '../widgets/overlays.dart';
import 'favorites_page.dart';
import 'home_page.dart';
import 'navigation.dart';
import 'orders_page.dart';
import 'profile_page.dart';

/// Halaman dengan tab bar di bawah.
class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  Future<void> _showNewTerms(String version) async {
    final agreed = await showAppDialog(
      context,
      dismissible: false,
      title: 'Syarat & Ketentuan diperbarui',
      message:
          'Versi terbarunya berlaku buat booking kamu berikutnya. Baca dulu '
          'kalau perlu, ya.',
      cancel: 'Baca Dulu',
      confirm: 'Setuju',
    );
    if (!mounted) return;
    if (agreed) {
      await context.attempt(() => context.app.acceptTerms(version));
    } else {
      context.openTerms();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    if (app.newTermsVersion case final version? when !app.termsShown) {
      app.termsShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showNewTerms(version);
      });
    }
    return Scaffold(
      bottomNavigationBar: AppTabBar(
        active: app.tab,
        onSelected: app.selectTab,
      ),
      body: switch (app.tab) {
        AppTab.home => const HomePage(),
        AppTab.orders => const OrdersPage(),
        AppTab.favorites => const FavoritesPage(),
        AppTab.profile => const ProfilePage(),
      },
    );
  }
}
