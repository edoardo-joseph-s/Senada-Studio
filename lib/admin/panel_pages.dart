import 'package:material_ui/material_ui.dart';

import 'admin_shell.dart';
import 'admin_state.dart';
import 'data/panel_bookings.dart';
import 'pages/bookings_page.dart';
import 'pages/overview_page.dart';
import 'pages/payments_page.dart';
import 'pages/payouts_page.dart';
import 'pages/refunds_page.dart';
import 'pages/search_page.dart';
import 'widgets/panel_parts.dart';

/// Satu alamat di panel. [builder] menerima bagian alamat setelah [slug],
/// mis. kode booking, dan isi setelah tanda tanya.
class PanelPage {
  const PanelPage(
    this.slug,
    this.label,
    this.builder, {
    this.icon,
    this.group,
    this.area,
    this.badge,
  });

  final String slug;
  final String label;
  final Widget Function(String? id, Map<String, String> query) builder;

  /// Tanpa ikon berarti tidak tampil di menu.
  final String? icon;

  /// Judul kelompok yang muncul di atas menu ini.
  final String? group;
  final PanelArea? area;

  /// Jumlah yang menunggu ditangani.
  final int Function(AdminState admin)? badge;
}

final teamPages = [
  PanelPage('', 'Ringkasan', (_, _) => const OverviewPage(), icon: 'home'),
  PanelPage(
    'booking',
    'Booking',
    (code, _) => code == null ? const BookingsPage() : BookingDetailPage(code),
    icon: 'ticket',
    group: 'Transaksi',
    area: PanelArea.booking,
  ),
  PanelPage(
    'pembayaran',
    'Pembayaran',
    (code, _) => code == null ? const PaymentsPage() : MatchPaymentPage(code),
    icon: 'payment',
    area: PanelArea.money,
  ),
  PanelPage(
    'refund',
    'Refund',
    (code, _) => RefundsPage(code),
    icon: 'refund',
    area: PanelArea.money,
    badge: (admin) => admin.refundCount(RefundStatus.waiting),
  ),
  PanelPage(
    'pencairan',
    'Pencairan',
    (_, _) => const PayoutsPage(),
    icon: 'payout',
    area: PanelArea.money,
  ),
  PanelPage(
    'cari',
    'Pencarian',
    (_, query) => SearchPage(query['q'] ?? ''),
    area: PanelArea.booking,
  ),
];

final studioPages = [
  PanelPage('', 'Ringkasan', (_, _) => const _ComingSoon(), icon: 'home'),
];

class _ComingSoon extends StatelessWidget {
  const _ComingSoon();

  @override
  Widget build(BuildContext context) => const PanelScaffold(
    title: 'Ringkasan',
    children: [
      EmptyPanel(
        icon: 'clock',
        title: 'Ringkasan belum tersedia',
        text: 'Halaman ini dibuat di bagian berikutnya.',
      ),
    ],
  );
}
