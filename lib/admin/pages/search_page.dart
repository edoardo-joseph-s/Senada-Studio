import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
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
    return PanelScaffold(
      title: 'Hasil untuk “$query”',
      back: true,
      children: [
        if (bookings.isEmpty)
          EmptyPanel(
            icon: 'search',
            title: '“$query” nggak ketemu',
            text: 'Cek ejaannya, atau cari pakai kode booking.',
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [const PanelHeading('Booking'), BookingTable(bookings)],
          ),
      ],
    );
  }
}
