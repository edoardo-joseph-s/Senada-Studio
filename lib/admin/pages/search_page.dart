import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_icon.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../widgets/booking_parts.dart';
import '../widgets/panel_parts.dart';

/// Hasil dari kolom cari di kepala halaman.
class SearchPage extends StatelessWidget {
  const SearchPage(this.query, {super.key});

  final String query;

  @override
  Widget build(BuildContext context) {
    final bookings = [
      for (final b in context.admin.bookings)
        if (b.matches(query)) b,
    ];
    final users = [
      if (context.admin.access(PanelArea.users) != PanelAccess.none)
        for (final user in context.admin.users)
          if ('${user.name} ${user.email}'.toLowerCase().contains(
            query.trim().toLowerCase(),
          ))
            user,
    ];
    return PanelScaffold(
      title: 'Hasil untuk “$query”',
      back: true,
      children: [
        if (users.isNotEmpty)
          PanelCard(
            title: 'Pengguna',
            children: [
              // Yang paling cocok saja, sisanya ada di halaman Pengguna.
              for (final user in users.take(5))
                InkWell(
                  onTap: () => context.open('/pengguna/${user.email}'),
                  child: Row(
                    spacing: AppSpace.md,
                    children: [
                      InitialsAvatar(initialsOf(user.name)),
                      Expanded(
                        child: TwoLines(
                          user.name,
                          '${user.email} · '
                          '${context.admin.bookingsOf(user).length} booking',
                        ),
                      ),
                      AppIcon(
                        'chevron_right',
                        color: context.colors.textSecondary,
                        size: 16,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (bookings.isEmpty && users.isEmpty)
          EmptyPanel(
            icon: 'search',
            title: '“$query” nggak ketemu',
            text: 'Cek ejaannya, atau cari pakai kode booking.',
          ),
        if (bookings.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [const PanelHeading('Booking'), BookingTable(bookings)],
          ),
      ],
    );
  }
}
