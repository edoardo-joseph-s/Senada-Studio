import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

enum AppTab {
  home('Beranda', 'explore', 'explore_active'),
  orders('Pesanan', 'calendar', 'calendar_active'),
  favorites('Favorit', 'bookmark', 'bookmark_filled'),
  profile('Profil', 'profile', 'profile_active');

  const AppTab(this.label, this.icon, this.activeIcon);

  final String label;
  final String icon;
  final String activeIcon;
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
                            tab == active ? tab.activeIcon : tab.icon,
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
