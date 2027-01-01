import 'package:material_ui/material_ui.dart';

import '../models/order.dart';
import '../models/studio.dart';
import '../widgets/overlays.dart';
import 'payment_page.dart';
import 'schedule_page.dart';
import 'studio_detail_page.dart';

/// Tujuan yang dipakai banyak halaman.
extension AppNavigation on BuildContext {
  void openStudio(Studio studio) => push(StudioDetailPage(studio));

  /// [replace] dipakai dari halaman hasil, supaya kembali tidak ke sana lagi.
  void bookStudio(Studio studio, {bool replace = false}) {
    if (replace) {
      Navigator.of(this).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => SchedulePage(studio)),
      );
    } else {
      push(SchedulePage(studio));
    }
  }

  /// Kembali dari pembayaran langsung ke halaman utama, bukan Pilih Jadwal.
  void openPayment(Order order) => Navigator.of(this).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => PaymentPage(order)),
    (route) => route.isFirst,
  );

  void openOrders({String? message}) {
    goHome();
    toast(message ?? 'Halaman Pesanan belum tersedia', icon: 'info');
  }

  void openSupport() => comingSoon('Kirim Pertanyaan');

  void goHome() => Navigator.of(this).popUntil((route) => route.isFirst);
}
