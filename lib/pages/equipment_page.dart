import 'package:material_ui/material_ui.dart';

import '../models/studio.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/overlays.dart';

/// Ikon menurut nama alatnya, karena di server cuma ada kategorinya.
String gearIcon(Gear gear) {
  final name = gear.name.toLowerCase();
  for (final (word, icon) in const [
    ('drum', 'drum'),
    ('ampli', 'amp'),
    ('bass', 'bass'),
    ('gitar', 'guitar'),
    ('keyboard', 'keyboard'),
    ('piano', 'keyboard'),
    ('mixer', 'mixer'),
    ('headphone', 'headphone'),
    ('kabel', 'cable'),
    ('mic', 'mic'),
    ('speaker', 'speaker'),
  ]) {
    if (name.contains(word)) return icon;
  }
  return 'tool';
}

class EquipmentPage extends StatelessWidget {
  const EquipmentPage(this.studio, {super.key});

  final Studio studio;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final groups = <String, List<(Gear, Room)>>{};
    for (final room in studio.rooms) {
      for (final gear in room.gear) {
        (groups[gear.category] ??= []).add((gear, room));
      }
    }
    return AppPage(
      title: 'Alat di Ruangan',
      subtitle: studio.name,
      padding: AppPage.listPadding,
      empty: groups.isEmpty
          ? const EmptyState(
              icon: 'tool',
              title: 'Belum ada daftar alat',
              message: 'Tanya langsung ke studionya setelah booking, ya.',
            )
          : null,
      children: [
        for (final MapEntry(key: group, value: items) in groups.entries)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                group,
                style: AppText.title.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpace.md),
              for (final (index, (gear, room)) in items.indexed) ...[
                if (index > 0) const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                  child: Row(
                    spacing: AppSpace.md,
                    children: [
                      AppIcon(gearIcon(gear), color: colors.textPrimary),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              gear.name,
                              style: AppText.subtitle.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            Text(
                              '${gear.brand} · ${room.name}',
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
                          gear.inService ? 'Diservis' : '${gear.count} unit',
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
