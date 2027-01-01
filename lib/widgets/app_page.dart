import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_button.dart';
import 'overlays.dart';

/// Kerangka halaman: header judul di tengah, isi yang bisa digulir, dan bar
/// tombol di bawah.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.showBack = true,
    this.onBack,
    this.bottom,
    this.headerLine = false,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpace.screen,
      AppSpace.sm,
      AppSpace.screen,
      AppSpace.xl,
    ),
    this.spacing = AppSpace.xl,
    this.empty,
  });

  /// Jarak untuk halaman daftar dan teks, sedikit lebih longgar di atas.
  static const listPadding = EdgeInsets.fromLTRB(
    AppSpace.screen,
    AppSpace.lg,
    AppSpace.screen,
    AppSpace.xl,
  );

  final String title;
  final String? subtitle;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget? bottom;
  final bool headerLine;
  final EdgeInsets padding;
  final double spacing;
  final List<Widget> children;

  /// Tampil di tengah sisa layar, di bawah [children].
  final EmptyState? empty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: bottom == null ? null : BottomBar(child: bottom!),
      body: SafeArea(
        bottom: bottom == null,
        child: Column(
          children: [
            _header(context),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  if (children.isNotEmpty)
                    SliverPadding(
                      padding: padding,
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: spacing,
                          children: children,
                        ),
                      ),
                    ),
                  if (empty != null) SliverEmpty(empty!),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.sm,
        AppSpace.screen,
        subtitle == null ? AppSpace.sm : AppSpace.md,
      ),
      decoration: headerLine
          ? BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.border)),
            )
          : null,
      child: Row(
        children: [
          if (showBack)
            AppIconButton(
              'arrow_left',
              label: 'Kembali',
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            ),
          Expanded(
            child: Column(
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppText.title.copyWith(color: colors.textPrimary),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (showBack) const SizedBox(width: 44),
        ],
      ),
    );
  }
}

/// Bar di bawah layar dengan garis atas, untuk tombol utama.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.background,
      shape: Border(top: BorderSide(color: colors.border)),
      child: SafeArea(
        top: false,
        // Ikut naik di atas keyboard.
        minimum: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.screen,
            vertical: AppSpace.md,
          ),
          // Column supaya tingginya mengikuti isi, bukan setinggi layar.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [child],
          ),
        ),
      ),
    );
  }
}

/// Dua tombol sama lebar.
class ButtonPair extends StatelessWidget {
  const ButtonPair(
    this.first,
    this.second, {
    super.key,
    this.gap = AppSpace.sm,
  });

  final Widget first;
  final Widget second;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: gap,
      children: [
        Expanded(child: first),
        Expanded(child: second),
      ],
    );
  }
}
