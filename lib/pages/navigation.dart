import 'package:flutter/widgets.dart';

import '../models/studio.dart';
import '../widgets/overlays.dart';

/// Tujuan yang dipakai banyak halaman.
extension AppNavigation on BuildContext {
  void openStudio(Studio studio) => comingSoon('Detail Studio');
}
