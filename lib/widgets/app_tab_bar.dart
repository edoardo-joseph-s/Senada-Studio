import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

enum AppTab {
  home('Beranda', 'explore_active'),
  orders('Pesanan', 'calendar'),
  favorites('Favorit', 'bookmark'),
  profile('Profil', 'profile');

  const AppTab(this.label, this.icon);

  final String label;
  final String icon;
}

class AppTabBar extends StatelessWidget {
  const AppTabBar({super.key, required this.active, required this.onSelected});

  final AppTab active;
  final ValueChanged<AppTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.background,
      shape: Border(top: BorderSide(color: colors.border)),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final tab in AppTab.values)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: tab == active,
                  child: InkWell(
                    onTap: () => onSelected(tab),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 9.5, 0, 8.5),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpace.xs,
                        children: [
                          AppIcon(
                            tab.icon,
                            color: tab == active
                                ? colors.accent
                                : colors.textMuted,
                          ),
                          Text(
                            tab.label,
                            style: AppText.caption.copyWith(
                              color: tab == active
                                  ? colors.accent
                                  : colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
