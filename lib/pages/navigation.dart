import 'package:flutter/widgets.dart';

import '../models/studio.dart';
import '../widgets/overlays.dart';
import 'studio_detail_page.dart';

/// Tujuan yang dipakai banyak halaman.
extension AppNavigation on BuildContext {
  void openStudio(Studio studio) => push(StudioDetailPage(studio));

  void bookStudio(Studio studio) => comingSoon('Pilih Jadwal');

  void goHome() => Navigator.of(this).popUntil((route) => route.isFirst);
}
