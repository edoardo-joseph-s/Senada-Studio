import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/overlays.dart';
import 'admin_shell.dart';
import 'admin_state.dart';
import 'pages/auth_page.dart';
import 'panel_pages.dart';
import 'studio/partner_page.dart';
import 'widgets/panel_parts.dart';

class AdminApp extends StatelessWidget {
  const AdminApp({super.key, required this.state});

  final AdminState state;

  @override
  Widget build(BuildContext context) {
    return AdminScope(
      notifier: state,
      child: MaterialApp(
        title: 'Panel Senada Studio',
        debugShowCheckedModeBanner: false,
        // Design panel cuma ada versi terang.
        theme: AppTheme.light.copyWith(
          snackBarTheme: AppTheme.light.snackBarTheme.copyWith(width: 380),
        ),
        onGenerateRoute: (settings) => PageRouteBuilder<void>(
          settings: settings,
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (_, _, _) => _Gate(Uri.parse(settings.name ?? '/')),
        ),
      ),
    );
  }
}

/// Login dulu, lalu cek peran, baru halamannya.
class _Gate extends StatelessWidget {
  const _Gate(this.uri);

  final Uri uri;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final account = admin.account;
    Widget loading() => Scaffold(
      body: LoadState(
        admin.failure ?? admin.sessionError,
        onRetry: admin.restart,
      ),
    );
    if (account == null) {
      return admin.opening || admin.isLoading || admin.failure != null
          ? loading()
          : const AuthPage();
    }

    final parts = uri.pathSegments;
    final slug = parts.firstOrNull ?? '';
    if (admin.mustRegister ||
        slug == 'daftar' && account.role == PanelRole.owner) {
      return const PartnerPage();
    }
    if (!account.role.team && admin.ownStudios.isEmpty) return loading();
    final page = (account.role.team ? teamPages : studioPages)
        .where((page) => page.slug == slug)
        .firstOrNull;
    if (page == null) {
      return PanelScaffold(
        title: 'Halaman nggak ketemu',
        children: [
          EmptyPanel(
            icon: 'search',
            title: 'Halaman ini nggak ada',
            text: 'Alamatnya mungkin salah ketik atau sudah dipindah.',
            actions: [
              PanelButton('Ke Ringkasan', onPressed: () => context.goTo('/')),
            ],
          ),
        ],
      );
    }
    if (admin.access(page.area) == PanelAccess.none) {
      return PanelScaffold(
        title: 'Akses terbatas',
        back: true,
        children: [
          EmptyPanel(
            icon: 'lock',
            title: 'Peranmu nggak bisa membuka halaman ini',
            text:
                '${page.label} nggak termasuk akses ${account.role.label}. '
                'Kalau kamu butuh, minta aksesnya ke '
                '${account.role.team ? 'admin utama' : 'pemilik studio'}.',
            actions: [
              PanelButton('Ke Ringkasan', onPressed: () => context.goTo('/')),
            ],
          ),
        ],
      );
    }
    return page.builder(parts.elementAtOrNull(1), uri.queryParameters);
  }
}
