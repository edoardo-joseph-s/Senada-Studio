import 'package:material_ui/material_ui.dart';

import '../models/order.dart';
import '../models/review.dart';
import '../models/studio.dart';
import '../state/app_state.dart';
import '../widgets/app_tab_bar.dart';
import '../widgets/overlays.dart';
import 'auth_pages.dart';
import 'legal_page.dart';
import 'my_reviews_page.dart';
import 'order_detail_page.dart';
import 'payment_page.dart';
import 'refund_page.dart';
import 'reviews_page.dart';
import 'schedule_page.dart';
import 'studio_detail_page.dart';
import 'support_page.dart';
import 'ticket_page.dart';
import 'write_review_page.dart';

/// Tujuan yang dipakai banyak halaman.
extension AppNavigation on BuildContext {
  void openStudio(Studio studio) {
    app.markViewed(studio);
    push(StudioDetailPage(studio));
  }

  void signIn() {
    final login = app.login;
    push(
      login.email != null && !login.verified
          ? const VerifyEmailPage()
          : const LoginPage(),
    );
  }

  /// Kalau belum masuk, pindah ke tab Profil yang punya tombol Masuk.
  bool _requireLogin() {
    if (app.blockedReason case final reason?) {
      showBlocked(reason);
      return false;
    }
    if (app.signedIn) return true;
    app.selectTab(AppTab.profile);
    Navigator.of(this).popUntil((route) => route.isFirst);
    toast('Masuk dulu buat lanjut', icon: 'info');
    return false;
  }

  Future<void> showBlocked(String reason) async {
    final write = await showAppDialog(
      this,
      title: 'Akunmu lagi diblokir',
      message:
          'Alasannya: $reason. Kalau menurutmu keliru, kirim pesan ke tim '
          'Senada.',
      cancel: 'Tutup',
      confirm: 'Kirim Pesan',
    );
    if (write && mounted) openSupport();
  }

  void toggleSaved(Studio studio) {
    if (_requireLogin()) attempt(() => app.toggleSaved(studio));
  }

  /// [replace] dipakai dari halaman hasil, supaya kembali tidak ke sana lagi.
  void bookStudio(Studio studio, {bool replace = false}) {
    if (!_requireLogin()) return;
    if (replace) {
      this.replace(SchedulePage(studio));
    } else {
      push(SchedulePage(studio));
    }
  }

  void openPayment(Order order) => openResult(PaymentPage(order));

  /// Kembali dari halaman hasil langsung ke halaman utama, bukan ke formulir.
  void openResult(Widget page) => Navigator.of(this).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => page),
    (route) => route.isFirst,
  );

  void openTicket(Order order) => push(TicketPage(order));

  void openRefund(Order order) => push(RefundPage(order));

  void writeReview(Order order) => push(WriteReviewPage(order));

  void openOrders({
    String? message,
    String icon = 'info',
    bool history = false,
  }) {
    app.openOrders(history: history);
    Navigator.of(this).popUntil((route) => route.isFirst);
    if (message != null) toast(message, icon: icon);
  }

  void openOrder(Order order) => push(OrderDetailPage(order));

  void openTerms() => push(const LegalPage.terms());

  /// Yang diblokir tetap bisa mengirim pesan.
  void openSupport({Order? order}) {
    if (app.signedIn || _requireLogin()) push(SupportPage(order: order));
  }

  void openMyReviews() => push(const MyReviewsPage());

  void reportReview(Review review) {
    if (_requireLogin()) showReportSheet(this, review);
  }

  void goHome() {
    app.selectTab(AppTab.home);
    Navigator.of(this).popUntil((route) => route.isFirst);
  }
}
