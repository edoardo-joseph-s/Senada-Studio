import 'package:material_ui/material_ui.dart';

import 'admin_state.dart';
import 'data/panel_bookings.dart';
import 'pages/banners_page.dart';
import 'pages/bookings_page.dart';
import 'pages/content_page.dart';
import 'pages/log_page.dart';
import 'pages/notifications_page.dart';
import 'pages/overview_page.dart';
import 'pages/payments_page.dart';
import 'pages/payouts_page.dart';
import 'pages/places_page.dart';
import 'pages/refunds_page.dart';
import 'pages/reviews_page.dart';
import 'pages/rules_page.dart';
import 'pages/search_page.dart';
import 'pages/studios_page.dart';
import 'pages/support_page.dart';
import 'pages/team_page.dart';
import 'pages/users_page.dart';
import 'studio/check_in_page.dart';
import 'studio/dashboard_page.dart';
import 'studio/gear_page.dart';
import 'studio/income_page.dart';
import 'studio/rooms_page.dart';
import 'studio/schedule_page.dart';
import 'studio/staff_page.dart';
import 'studio/studio_bookings_page.dart';
import 'studio/studio_reviews_page.dart';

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
  PanelPage(
    'studio',
    'Studio',
    (slug, query) => slug != null
        ? StudioDetailPage(slug)
        : StudiosPage(
            tab: query['tab'] == 'pengajuan'
                ? StudioTab.applications
                : StudioTab.all,
          ),
    icon: 'building',
    group: 'Mitra & pengguna',
    area: PanelArea.studios,
    badge: (admin) => admin.waitingApplications,
  ),
  PanelPage(
    'pengguna',
    'Pengguna',
    (email, _) => email == null ? const UsersPage() : UserDetailPage(email),
    icon: 'profile',
    area: PanelArea.users,
  ),
  PanelPage(
    'ulasan',
    'Ulasan',
    (_, _) => const ReviewsPage(),
    icon: 'star_outline',
    area: PanelArea.studios,
    badge: (admin) => admin.reportedReviews,
  ),
  PanelPage(
    'banner',
    'Banner',
    (id, _) => id == null ? const BannersPage() : BannerEditPage(id),
    icon: 'image',
    group: 'Isi aplikasi',
    area: PanelArea.content,
  ),
  PanelPage(
    'notifikasi',
    'Notifikasi',
    (id, query) => id == null
        ? NotificationsPage(promo: query['tab'] == 'promo')
        : PromoEditPage(id),
    icon: 'bell',
    area: PanelArea.content,
  ),
  PanelPage(
    'konten',
    'Konten',
    (slug, _) => slug == null ? const ContentPage() : PolicyEditPage(slug),
    icon: 'document',
    area: PanelArea.content,
  ),
  PanelPage(
    'area',
    'Area & Kategori',
    (_, _) => const PlacesPage(),
    icon: 'location',
    area: PanelArea.places,
  ),
  PanelPage(
    'bantuan',
    'Bantuan',
    (_, _) => const SupportPage(),
    icon: 'chat',
    group: 'Lainnya',
    area: PanelArea.users,
    badge: (admin) => admin.openTickets,
  ),
  PanelPage(
    'aturan',
    'Aturan & Biaya',
    (_, _) => const RulesPage(),
    icon: 'settings',
    area: PanelArea.rules,
  ),
  PanelPage(
    'tim',
    'Tim & Akses',
    (_, _) => const TeamPage(),
    icon: 'people',
    area: PanelArea.rules,
  ),
  PanelPage(
    'log',
    'Log Aktivitas',
    (_, _) => const LogPage(),
    icon: 'file',
    area: PanelArea.rules,
  ),
  PanelPage('akun', 'Akun saya', (_, _) => const AccountPage()),
];

final studioPages = [
  PanelPage('', 'Ringkasan', (_, _) => const DashboardPage(), icon: 'home'),
  PanelPage(
    'jadwal',
    'Jadwal',
    (_, _) => const SchedulePage(),
    icon: 'calendar',
    group: 'Operasional',
    area: PanelArea.schedule,
  ),
  PanelPage(
    'booking',
    'Booking',
    (id, query) => id == null
        ? StudioBookingsPage(query: query['q'] ?? '')
        : StudioBookingPage(id),
    icon: 'ticket',
    area: PanelArea.booking,
  ),
  PanelPage(
    'check-in',
    'Check-in',
    (code, _) => CheckInPage(code: code),
    icon: 'scan',
    area: PanelArea.checkIn,
  ),
  PanelPage(
    'room',
    'Studio & Room',
    (name, _) => name == null ? const StudioProfilePage() : EditRoomPage(name),
    icon: 'building',
    group: 'Studio saya',
    area: PanelArea.studioProfile,
  ),
  PanelPage(
    'alat',
    'Alat',
    (_, query) => GearPage(room: query['room']),
    icon: 'tool',
    area: PanelArea.tools,
    badge: (admin) => admin.gearInService.length,
  ),
  PanelPage(
    'ulasan',
    'Ulasan',
    (_, _) => const StudioReviewsPage(),
    icon: 'star_outline',
    area: PanelArea.studioProfile,
    badge: (admin) => admin.unanswered.length,
  ),
  PanelPage(
    'pendapatan',
    'Pendapatan',
    (_, _) => const IncomePage(),
    icon: 'wallet',
    group: 'Usaha',
    area: PanelArea.income,
  ),
  PanelPage(
    'staf',
    'Staf',
    (_, _) => const StaffPage(),
    icon: 'people',
    area: PanelArea.staff,
  ),
  PanelPage(
    'pengaturan',
    'Pengaturan',
    (_, _) => const StudioSettingsPage(),
    icon: 'settings',
  ),
];
