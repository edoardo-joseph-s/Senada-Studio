import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/sample_orders.dart';
import '../data/sample_profile.dart';
import '../data/sample_studios.dart';
import '../models/dates.dart';
import '../models/order.dart';
import '../models/review.dart';
import '../models/studio.dart';
import '../widgets/app_tab_bar.dart';

enum BookingError { slotTaken, blocked }

/// State bersama semua halaman. Semuanya di memori.
/// shortcut: hilang waktu aplikasi ditutup, ganti isinya dengan panggilan API
/// kalau login dan backend booking sudah siap.
class AppState extends ChangeNotifier {
  AppState({DateTime Function()? clock}) : now = clock ?? _sampleClock;

  /// Semua data contoh bertanggal di sekitar 27 Des 2026, jadi jamnya ikut.
  /// Ganti dengan `DateTime.now` begitu datanya dari server.
  final DateTime Function() now;

  static final _sinceStart = Stopwatch()..start();
  static DateTime _sampleClock() =>
      DateTime(2026, 12, 27, 9, 41).add(_sinceStart.elapsed);

  AppTab tab = AppTab.home;
  bool signedIn = true;
  String name = 'Nama Pengguna';
  final email = 'nama@email.com';
  String phone = '0812-0000-0000';
  String? photo;

  /// Pemberitahuan S&K baru cukup muncul sekali selama aplikasi terbuka.
  bool termsShown = false;

  /// Promo mati dari awal, sisanya nyala.
  final mutedNotifications = {'Promo'};
  final supportMessages = <({String text, DateTime at})>[];
  late final viewed = sampleViewed(now());

  /// Ulasan dari pesanan lama yang tidak ada lagi di [orders].
  final pastReviews = [...samplePastReviews];

  /// Tab Riwayat yang terbuka di Pesanan Saya.
  bool showHistory = false;

  /// Akun yang diblokir admin tidak bisa booking.
  bool blocked = false;
  final saved = {
    SampleStudios.akustika,
    SampleStudios.bintaro,
    SampleStudios.kemang,
    SampleStudios.nadaKita,
  };

  /// Judul notifikasi yang sudah dibuka.
  final readNotifications = <String>{};

  /// Kota yang dipilih di Pilih Lokasi.
  String city = 'Jakarta Barat';
  final recentSearches = ['Kemanggisan', 'Jakarta Barat', 'Akustika Space'];
  final orders = sampleOrders();
  Timer? _expiry;

  void selectTab(AppTab value) {
    tab = value;
    notifyListeners();
  }

  void openOrders({bool history = false}) {
    tab = AppTab.orders;
    showHistory = history;
    notifyListeners();
  }

  /// shortcut: langsung masuk sebagai akun contoh, sambungkan ke halaman login
  /// begitu sudah dibuat.
  void signIn() {
    signedIn = true;
    notifyListeners();
  }

  void signOut() {
    signedIn = false;
    notifyListeners();
  }

  void updateProfile({required String name, required String phone}) {
    this.name = name;
    this.phone = phone;
    notifyListeners();
  }

  void setPhoto(String? value) {
    photo = value;
    notifyListeners();
  }

  void toggleNotification(String setting) {
    if (!mutedNotifications.remove(setting)) mutedNotifications.add(setting);
    notifyListeners();
  }

  void sendSupportMessage(String text) {
    supportMessages.add((text: text, at: now()));
    notifyListeners();
  }

  void markViewed(Studio studio) {
    viewed
      ..removeWhere((v) => v.studio.title == studio.title)
      ..insert(0, (studio: studio, at: now()));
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

  void markRead(String notification) {
    readNotifications.add(notification);
    notifyListeners();
  }

  Order? get unpaidOrder =>
      orders.where((o) => o.status == OrderStatus.unpaid).firstOrNull;

  /// Jam buka 10:00–22:00, jadi jam terakhir yang bisa dipakai 21.
  static const hours = [10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21];
  static const _sampleFullHours = {10, 11, 17};

  /// [moving] adalah pesanan yang sedang diubah jadwalnya, jadi slotnya sendiri
  /// tidak dihitung.
  bool isFree(
    Studio studio,
    String room,
    DateTime date,
    int hour, {
    Order? moving,
  }) {
    final at = DateTime(date.year, date.month, date.day, hour);
    if (!at.isAfter(now())) return false;
    if (_sampleFullHours.contains(hour)) return false;
    // Di data contoh, studio tanpa jam kosong berarti penuh hari ini.
    if (studio.slots.isEmpty && date.dateOnly == now().dateOnly) return false;
    return !orders.any(
      (o) =>
          o != moving &&
          o.status.holdsSlot &&
          o.studio.title == studio.title &&
          o.room == room &&
          !at.isBefore(o.start) &&
          at.isBefore(o.start.add(const Duration(hours: sessionHours))),
    );
  }

  /// Jam mulai sesi 2 jam yang memuat [hour], atau `null` kalau tidak muat.
  int? sessionStart(
    Studio studio,
    String room,
    DateTime date,
    int hour, {
    Order? moving,
  }) {
    bool free(int h) =>
        hours.contains(h) && isFree(studio, room, date, h, moving: moving);
    if (!free(hour)) return null;
    if (free(hour + 1)) return hour;
    if (free(hour - 1)) return hour - 1;
    return null;
  }

  bool _sessionFree(
    Studio studio,
    String room,
    DateTime start, {
    Order? moving,
  }) =>
      isFree(studio, room, start, start.hour, moving: moving) &&
      isFree(studio, room, start, start.hour + 1, moving: moving);

  /// Melempar [BookingError.slotTaken] kalau jam barunya keburu diambil.
  void reschedule(Order order, DateTime start) {
    if (!order.canChange(now()) ||
        !_sessionFree(order.studio, order.room, start, moving: order)) {
      throw BookingError.slotTaken;
    }
    order.start = start;
    notifyListeners();
  }

  void cancelOrder(Order order, [RefundAccount? account]) {
    if (account != null) {
      order.refund = Refund(
        RefundReason.customer,
        order.cancelRefund,
        account: account,
      );
    }
    setStatus(order, OrderStatus.cancelled);
  }

  /// Mengisi atau memperbaiki rekening untuk refund yang sudah disetujui.
  void sendRefundAccount(Order order, RefundAccount account) {
    order.refund!
      ..account = account
      ..onHold = false;
    notifyListeners();
  }

  void addReview(Order order, Review review) {
    order.review = review;
    notifyListeners();
  }

  /// Melempar [BookingError] kalau slotnya keburu diambil atau akun diblokir.
  Order createOrder(Studio studio, String room, DateTime start, String note) {
    if (blocked) throw BookingError.blocked;
    if (!_sessionFree(studio, room, start)) throw BookingError.slotTaken;
    final order = Order(
      code: _nextCode(start),
      studio: studio,
      room: room,
      start: start,
      note: note,
      status: OrderStatus.unpaid,
      payBefore: now().add(paymentWindow),
    );
    orders.add(order);
    _expiry?.cancel();
    _expiry = Timer(paymentWindow, () {
      if (order.status == OrderStatus.unpaid) {
        setStatus(order, OrderStatus.expired);
      }
    });
    notifyListeners();
    return order;
  }

  int _lastNumber = 83;
  String _nextCode(DateTime date) {
    String pad(int value, int width) => '$value'.padLeft(width, '0');
    return 'SND-${pad(date.day, 2)}${pad(date.month, 2)}-'
        '${pad(++_lastNumber, 3)}';
  }

  void setStatus(Order order, OrderStatus status) {
    order.status = status;
    if (status == OrderStatus.active) order.paidAt ??= now();
    if (unpaidOrder == null) _expiry?.cancel();
    notifyListeners();
  }

  /// Cek pembayaran yang masuk setelah waktunya habis. Booking jadi aktif
  /// kalau slotnya masih kosong, kalau tidak uangnya kembali penuh.
  void checkLatePayment(Order order) {
    if (_sessionFree(order.studio, order.room, order.start)) {
      setStatus(order, OrderStatus.active);
    } else {
      order.refund = Refund(RefundReason.latePayment, order.pricing.total);
      setStatus(order, OrderStatus.cancelled);
    }
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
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
