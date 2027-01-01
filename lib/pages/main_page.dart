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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showNewTerms());
  }

  /// shortcut: muncul tiap aplikasi dibuka, simpan persetujuannya di server.
  Future<void> _showNewTerms() async {
    if (!mounted || context.app.termsShown) return;
    context.app.termsShown = true;
    final agreed = await showAppDialog(
      context,
      dismissible: false,
      title: 'Syarat & Ketentuan diperbarui',
      message:
          'Yang berubah: biaya layanan dan aturan booking hari yang sama. '
          'Berlaku buat booking baru mulai 4 Januari 2027.',
      cancel: 'Baca Dulu',
      confirm: 'Setuju',
    );
    if (!agreed && mounted) context.openTerms();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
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
