import 'package:material_ui/material_ui.dart';

import '../data/sample_details.dart';
import '../models/studio.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';

class EquipmentPage extends StatelessWidget {
  const EquipmentPage(this.studio, {super.key});

  final Studio studio;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppPage(
      title: 'Alat di Ruangan',
      subtitle: studio.title,
      padding: AppPage.listPadding,
      children: [
        for (final MapEntry(key: group, value: items)
            in SampleDetails.equipment.entries)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                group,
                style: AppText.title.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpace.md),
              for (final (index, (icon, name, detail, count))
                  in items.indexed) ...[
                if (index > 0) const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                  child: Row(
                    spacing: AppSpace.md,
                    children: [
                      AppIcon(icon, color: colors.textPrimary),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: AppText.subtitle.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            Text(
                              detail,
                              style: AppText.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 110),
                        child: Text(
                          count,
                          textAlign: TextAlign.end,
                          style: AppText.caption.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }
}
