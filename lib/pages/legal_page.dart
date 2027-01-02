import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_page.dart';
import '../widgets/overlays.dart';

/// Halaman teks bernomor yang isinya diatur di panel.
class LegalPage extends StatelessWidget {
  const LegalPage.terms({super.key})
    : title = 'Syarat & Ketentuan',
      id = 'syarat';

  const LegalPage.privacy({super.key})
    : title = 'Kebijakan Privasi',
      id = 'privasi';

  final String title;
  final String id;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final app = context.app;
    final legal = app.legalText(id);
    return AppPage(
      title: title,
      padding: AppPage.listPadding,
      empty: legal == null
          ? LoadState(app.errorOf('/konten/$id'), onRetry: app.touch)
          : null,
      children: [
        for (final (index, (title: heading, :text))
            in (legal?.sections ?? const []).indexed)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.xs,
            children: [
              Semantics(
                header: true,
                child: Text(
                  '${index + 1}. $heading',
                  style: AppText.subtitle.copyWith(color: colors.textPrimary),
                ),
              ),
              Text(
                text,
                style: AppText.body.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
      ],
    );
  }
}
