import 'package:material_ui/material_ui.dart';

import '../models/dates.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_page.dart';
import '../widgets/overlays.dart';
import '../widgets/studio_row.dart';

class ViewedPage extends StatelessWidget {
  const ViewedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final today = app.now().dateOnly;
    return AppPage(
      title: 'Terakhir Dilihat',
      padding: AppPage.listPadding,
      empty: app.viewed.isEmpty
          ? const EmptyState(
              icon: 'eye',
              title: 'Belum ada studio',
              message: 'Studio yang kamu buka bakal muncul di sini.',
            )
          : null,
      children: [
        for (final (title, items) in [
          ('Hari ini', app.viewed.where((v) => v.at.dateOnly == today)),
          ('Kemarin', app.viewed.where((v) => v.at.dateOnly != today)),
        ])
          if (items.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: AppText.subtitle.copyWith(
                    color: context.colors.textPrimary,
                  ),
                ),
                for (final (index, item) in items.indexed) ...[
                  if (index > 0) const Divider(),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.xs),
                    child: StudioRow(item.studio),
                  ),
                ],
              ],
            ),
      ],
    );
  }
}
