import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';
import 'overlays.dart';

/// Ikon bulat 40px untuk hasil berhasil, batal, atau menunggu.
class ResultIcon extends StatelessWidget {
  const ResultIcon(this.icon, {super.key});

  final String icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (fill, color) = switch (icon) {
      'check' => (colors.success, colors.background),
      'close' => (colors.border, colors.error),
      _ => (colors.border, colors.textPrimary),
    };
    return CircleAvatar(
      radius: 20,
      backgroundColor: fill,
      child: AppIcon(icon, color: color),
    );
  }
}

/// Halaman hasil tanpa header: ikon, judul, kartu, lalu tombol di bawah.
class ResultPage extends StatelessWidget {
  const ResultPage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.children,
    required this.actions,
  });

  final String icon;
  final String title;
  final String message;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screen,
                  AppSpace.xl,
                  AppSpace.screen,
                  AppSpace.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.xl,
                  children: [
                    Column(
                      spacing: AppSpace.lg,
                      children: [
                        ResultIcon(icon),
                        MessageText(
                          title: title,
                          message: message,
                          small: true,
                        ),
                      ],
                    ),
                    ...children,
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.md,
                AppSpace.screen,
                AppSpace.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.md,
                children: actions,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
