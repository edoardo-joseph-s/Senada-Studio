import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../models/dates.dart';
import '../widgets/app_icon.dart';
import '../widgets/overlays.dart';
import 'admin_state.dart';
import 'panel_pages.dart';
import 'widgets/panel_dialog.dart';
import 'widgets/panel_parts.dart';

extension PanelNavigation on BuildContext {
  /// Halaman menu menggantikan halaman sekarang, jadi tombol kembali di
  /// browser selalu berujung di Ringkasan.
  void goTo(String path) => path == '/'
      ? Navigator.of(this).popUntil((route) => route.isFirst)
      : Navigator.of(this)
            .pushNamedAndRemoveUntil(path, (route) => route.isFirst);

  /// Halaman detail di atas halaman sekarang.
  void open(String path) => Navigator.of(this).pushNamed(path);
}

/// Kerangka semua halaman panel: menu, kepala halaman, lalu isinya.
class PanelScaffold extends StatelessWidget {
  const PanelScaffold({
    super.key,
    required this.title,
    required this.children,
    this.back = false,
    this.area,
  });

  final String title;
  final List<Widget> children;
  final bool back;

  /// Menampilkan keterangan kalau perannya cuma boleh melihat bagian ini.
  final PanelArea? area;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final admin = context.admin;
    final waiting = admin.isLoading || admin.failure != null;
    final wide = MediaQuery.sizeOf(context).width >= 1024;
    return Scaffold(
      drawer: wide ? null : const Drawer(width: 248, child: _Sidebar()),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide) const SizedBox(width: 248, child: _Sidebar()),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(title, back: back, menu: !wide),
                Divider(color: colors.border),
                Expanded(
                  child: SingleChildScrollView(
                    key: PageStorageKey(title),
                    padding: EdgeInsets.all(wide ? AppSpace.xxl : AppSpace.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.xl,
                      children: [
                        if (admin.access(area) == PanelAccess.view)
                          const PanelNote(
                            'Peranmu cuma bisa melihat halaman ini, nggak bisa '
                            'mengubahnya.',
                          ),
                        if (waiting)
                          LoadState(admin.failure, onRetry: admin.touch)
                        else
                          ...children,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SenadaLogo extends StatelessWidget {
  const SenadaLogo({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpace.sm,
    children: [
      SvgPicture.asset('assets/icons/logo.svg', width: size, height: size),
      Flexible(
        child: Text(
          'Senada Studio',
          style: AppText.subtitle.copyWith(color: context.colors.textPrimary),
        ),
      ),
    ],
  );
}

class _Sidebar extends StatelessWidget {
  const _Sidebar();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final admin = context.admin;
    final role = admin.account!.role;
    final path = ModalRoute.of(context)?.settings.name ?? '/';
    final current = Uri.parse(path).pathSegments.firstOrNull ?? '';
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(right: BorderSide(color: colors.border)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.lg),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.sm,
                AppSpace.xs,
                AppSpace.sm,
                AppSpace.screen,
              ),
              child: SenadaLogo(size: 28),
            ),
            if (!role.team) const _StudioSwitcher(),
            for (final page in role.team ? teamPages : studioPages)
              if (page.icon != null) ...[
                if (page.group != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.md,
                      AppSpace.md,
                      AppSpace.md,
                      AppSpace.xs,
                    ),
                    child: PanelCaption(page.group!),
                  ),
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.xxs),
                  child: _MenuItem(
                    page,
                    selected: page.slug == current,
                    badge: page.badge?.call(admin) ?? 0,
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

/// Pindah studio untuk pemilik yang punya lebih dari satu.
class _StudioSwitcher extends StatelessWidget {
  const _StudioSwitcher();

  static const _addStudio = 'Tambah studio lain';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final admin = context.admin;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.lg),
      child: PanelMenu(
        width: 215,
        options: [
          for (final studio in admin.ownStudios) studio.name,
          if (admin.account!.role == PanelRole.owner) _addStudio,
        ],
        onSelected: (name) {
          if (name == _addStudio) return context.goTo('/daftar');
          admin.openStudio(
            admin.ownStudios.firstWhere((s) => s.name == name).id,
          );
          context.goTo('/');
        },
        builder: (open) => Semantics(
          button: true,
          label: 'Ganti studio',
          child: Material(
            color: colors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.tag),
              side: BorderSide(color: colors.borderStrong),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: open,
              child: SizedBox(
                height: 44,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
                  child: Row(
                    spacing: AppSpace.sm,
                    children: [
                      AppIcon(
                        'building',
                        color: colors.textSecondary,
                        size: 20,
                      ),
                      Expanded(
                        child: Text(
                          admin.studio.name,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.tableStrong.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      AppIcon(
                        'chevron_down_small',
                        color: colors.textSecondary,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem(this.page, {required this.selected, required this.badge});

  final PanelPage page;
  final bool selected;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.accentSubtle : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.tag),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.goTo('/${page.slug}'),
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
              child: Row(
                spacing: AppSpace.md,
                children: [
                  AppIcon(
                    page.icon!,
                    size: 20,
                    color: selected ? colors.accentText : colors.textSecondary,
                  ),
                  Expanded(
                    child: Text(
                      page.label,
                      overflow: TextOverflow.ellipsis,
                      style: (selected ? AppText.tableStrong : AppText.table)
                          .copyWith(
                            color: selected
                                ? colors.accentText
                                : colors.textPrimary,
                          ),
                    ),
                  ),
                  if (badge > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: AppSpace.xxs,
                      ),
                      decoration: ShapeDecoration(
                        color: colors.background,
                        shape: StadiumBorder(
                          side: BorderSide(color: colors.border),
                        ),
                      ),
                      child: Text(
                        '$badge',
                        style: AppText.caption.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title, {required this.back, required this.menu});

  final String title;
  final bool back;
  final bool menu;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final account = context.admin.account!;
    void search(String text) {
      final query = Uri.encodeQueryComponent(text.trim());
      if (query.isEmpty) return;
      context.goTo(account.role.team ? '/cari?q=$query' : '/booking?q=$query');
    }

    return SizedBox(
      height: 71,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: menu ? AppSpace.lg : AppSpace.xxl,
        ),
        child: Row(
          spacing: AppSpace.lg,
          children: [
            if (menu)
              _RoundButton(
                label: 'Menu',
                onPressed: () => Scaffold.of(context).openDrawer(),
                child: const Icon(Icons.menu, size: 20),
              ),
            if (back)
              _RoundButton(
                label: 'Kembali',
                // Dibuka langsung dari alamat: tidak ada halaman sebelumnya.
                onPressed: () => Navigator.canPop(context)
                    ? Navigator.pop(context)
                    : context.goTo('/'),
                child: AppIcon(
                  'chevron_left',
                  color: colors.textPrimary,
                  size: 20,
                ),
              ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title.copyWith(color: colors.textPrimary),
                ),
              ),
            ),
            if (!menu)
              PanelSearch(
                hint: account.role.team
                    ? 'Cari kode booking, nama, atau studio'
                    : 'Cari kode booking atau nama penyewa',
                width: 340,
                outlined: false,
                onSubmitted: search,
              ),
            _RoundButton(
              label: 'Notifikasi',
              onPressed: () => _showCorner(context, 380, const _Notices()),
              child: AppIcon('bell', color: colors.textPrimary, size: 20),
            ),
            _RoundButton(
              label: 'Profil',
              filled: true,
              onPressed: () => _showCorner(context, 280, const _ProfileMenu()),
              child: PanelText(
                initialsOf(account.name),
                strong: true,
                muted: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.label,
    required this.onPressed,
    required this.child,
    this.filled = false,
  });

  final String label;
  final VoidCallback onPressed;
  final Widget child;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        child: Material(
          color: filled ? colors.surface : colors.background,
          shape: CircleBorder(
            side: filled
                ? BorderSide.none
                : BorderSide(color: colors.borderStrong),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(dimension: 38, child: Center(child: child)),
          ),
        ),
      ),
    );
  }
}

/// Kotak di pojok kanan atas, di bawah kepala halaman.
Future<void> _showCorner(BuildContext context, double width, Widget child) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.transparent,
    builder: (context) => Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.lg,
          64,
          AppSpace.xxl,
          AppSpace.lg,
        ),
        child: SizedBox(
          width: width,
          child: Material(
            color: context.colors.background,
            elevation: 8,
            shadowColor: context.colors.overlay,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
              side: BorderSide(color: context.colors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(child: child),
          ),
        ),
      ),
    ),
  );
}

class _Notices extends StatelessWidget {
  const _Notices();

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final team = admin.account!.role.team;
    final notices = admin.notices;
    final now = admin.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.screen,
            vertical: AppSpace.lg,
          ),
          child: PanelHeading(
            'Notifikasi',
            trailing: PanelLink('Tutup', onTap: () => Navigator.pop(context)),
          ),
        ),
        if (notices.isEmpty)
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpace.screen,
              0,
              AppSpace.screen,
              AppSpace.screen,
            ),
            child: PanelText('Belum ada notifikasi.', muted: true),
          ),
        for (final notice in notices) ...[
          const Divider(),
          InkWell(
            onTap: () {
              Navigator.pop(context);
              context.goTo(notice.path(team: team));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.screen,
                vertical: AppSpace.md,
              ),
              child: Row(
                spacing: AppSpace.md,
                children: [
                  Expanded(child: TwoLines(notice.title, notice.text)),
                  PanelCaption(agoLabel(notice.time, now)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

Future<void> confirmSignOut(BuildContext context) async {
  final admin = context.admin;
  final navigator = Navigator.of(context);
  final leave = await showPanelDialog(
    context,
    title: admin.account!.role.team
        ? 'Keluar dari panel?'
        : 'Keluar dari panel studio?',
    text: 'Kamu perlu masuk lagi buat membuka panel.',
    confirm: 'Ya, Keluar',
    width: 440,
  );
  if (!leave) return;
  navigator.popUntil((route) => route.isFirst);
  await admin.login.signOut();
}

class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu();

  @override
  Widget build(BuildContext context) {
    final account = context.admin.account;
    // Masih sempat digambar sewaktu menutup setelah keluar.
    if (account == null) return const SizedBox.shrink();
    final team = account.role.team;
    Widget item(String icon, String label, VoidCallback onTap) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.tag),
      child: SizedBox(
        height: 44,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
          child: Row(
            spacing: AppSpace.md,
            children: [
              AppIcon(icon, color: context.colors.textSecondary, size: 20),
              PanelText(label),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(AppSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xs,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpace.md),
            child: Row(
              spacing: AppSpace.md,
              children: [
                InitialsAvatar(initialsOf(account.name), size: 44),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PanelText(account.name, strong: true),
                      PanelCaption(
                        '${team ? 'Tim Senada' : context.admin.studio.name} · '
                        '${account.role.label}',
                      ),
                      PanelCaption(account.email),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          item(
            team ? 'profile' : 'settings',
            team ? 'Akun saya' : 'Pengaturan',
            () {
              Navigator.pop(context);
              context.goTo(team ? '/akun' : '/pengaturan');
            },
          ),
          item('logout', 'Keluar', () => confirmSignOut(context)),
        ],
      ),
    );
  }
}
