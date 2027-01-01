import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_icon.dart';
import 'panel_parts.dart';

/// Pop-up panel. Mengembalikan `true` kalau tombol utamanya ditekan.
/// [children] dibangun ulang setiap `update` dipanggil, dan tombol utama
/// nonaktif selama [canConfirm] bernilai `false`. Kalau [onConfirm]
/// mengembalikan `false`, pop-upnya tetap terbuka.
Future<bool> showPanelDialog(
  BuildContext context, {
  required String title,
  String? text,
  String? confirm,
  String cancel = 'Batal',
  double width = 520,
  List<Widget> Function(BuildContext context, VoidCallback update)? children,
  bool Function()? canConfirm,
  bool Function()? onConfirm,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: context.colors.overlay,
    builder: (context) {
      final colors = context.colors;
      return Dialog(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(AppSpace.screen),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
        child: SizedBox(
          width: width,
          child: StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.screen,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.lg,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpace.xs,
                          children: [
                            Text(
                              title,
                              style: AppText.title.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            if (text != null) PanelText(text, muted: true),
                          ],
                        ),
                      ),
                      SizedBox.square(
                        dimension: 32,
                        child: IconButton(
                          tooltip: 'Tutup',
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.pop(context),
                          icon: AppIcon(
                            'close',
                            color: colors.textSecondary,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  ...?children?.call(context, () => setState(() {})),
                  if (confirm != null)
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: AppSpace.md,
                      runSpacing: AppSpace.md,
                      children: [
                        PanelButton.outline(
                          cancel,
                          onPressed: () => Navigator.pop(context, false),
                        ),
                        PanelButton(
                          confirm,
                          onPressed: canConfirm?.call() ?? true
                              ? () {
                                  if (onConfirm?.call() ?? true) {
                                    Navigator.pop(context, true);
                                  } else {
                                    setState(() {});
                                  }
                                }
                              : null,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}
