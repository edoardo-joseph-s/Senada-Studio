import 'package:flutter/widgets.dart';

import '../models/studio.dart';
import '../widgets/app_tab_bar.dart';

/// State bersama semua halaman. Semuanya di memori.
/// shortcut: hilang waktu aplikasi ditutup, ganti isinya dengan panggilan API
/// kalau login dan backend booking sudah siap.
class AppState extends ChangeNotifier {
  AppTab tab = AppTab.home;
  bool signedIn = true;
  final saved = <Studio>{};

  /// Kota yang dipilih di Pilih Lokasi.
  String city = 'Jakarta Barat';
  final recentSearches = ['Kemanggisan', 'Jakarta Barat', 'Akustika Space'];

  void selectTab(AppTab value) {
    tab = value;
    notifyListeners();
  }

  void selectCity(String value) {
    city = value;
    notifyListeners();
  }

  void rememberSearch(String query) {
    recentSearches
      ..remove(query)
      ..insert(0, query);
    notifyListeners();
  }

  void toggleSaved(Studio studio) {
    if (!saved.remove(studio)) saved.add(studio);
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState super.notifier,
    required super.child,
  });
}

extension AppStateContext on BuildContext {
  /// Widget yang memanggil ini di `build` ikut dirender ulang saat berubah.
  AppState get app => dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
