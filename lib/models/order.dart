import 'dates.dart';
import 'review.dart';
import 'studio.dart';

enum OrderStatus {
  unpaid('Belum Bayar'),
  checking('Dicek'),
  active('Aktif'),
  done('Selesai'),
  noShow('Tidak Datang'),
  cancelled('Dibatalkan'),
  expired('Kedaluwarsa');

  const OrderStatus(this.label);

  final String label;

  /// Slotnya masih dipegang pesanan ini.
  bool get holdsSlot => this == unpaid || this == active;
}

const sessionHours = 2;
const paymentWindow = Duration(minutes: 5);
const maxDaysAhead = 7;

/// Rincian harga satu sesi, sama dengan aturan di backend.
class Pricing {
  const Pricing(this.pricePerHour);

  final int pricePerHour;

  static const serviceFee = 5000;
  static const appFee = 2000;

  int get rent => pricePerHour * sessionHours;
  int get tax => (rent * 0.11).round();
  int get total => rent + serviceFee + appFee + tax;
}

enum RefundReason { customer, studio, latePayment }

class RefundAccount {
  const RefundAccount({
    required this.bank,
    required this.number,
    required this.owner,
  });

  final String bank;
  final String number;
  final String owner;

  /// `BCA •••• 7890`
  String get masked => '$bank •••• ${number.substring(number.length - 4)}';
  String get label => '$masked a.n. $owner';
}

class Refund {
  Refund(this.reason, this.amount, {this.account, this.sentAt});

  final RefundReason reason;
  final int amount;

  /// Kosong selama pemesan belum mengisi rekening.
  RefundAccount? account;
  final DateTime? sentAt;

  /// Ditahan karena data rekeningnya tidak cocok.
  bool onHold = false;
}

class Order {
  Order({
    required this.code,
    required this.studio,
    required this.room,
    required this.start,
    required this.status,
    this.note = '',
    this.payBefore,
    this.paidAt,
    this.refund,
    this.review,
  });

  final String code;
  final Studio studio;

  /// Mis. `Room 1`.
  final String room;
  final String note;
  final DateTime? payBefore;
  DateTime start;
  OrderStatus status;
  DateTime? paidAt;
  Refund? refund;
  Review? review;

  Pricing get pricing => Pricing(studio.pricePerHour);
  String get roomLabel => '${studio.room} · $room';
  bool get isPaid =>
      refund != null ||
      status == OrderStatus.active ||
      status == OrderStatus.done ||
      status == OrderStatus.noShow;

  /// Dana yang kembali kalau pemesan yang membatalkan.
  int get cancelRefund => pricing.total - Pricing.serviceFee - Pricing.appFee;

  /// Hari terakhir untuk ubah jadwal atau batal.
  DateTime get changeDeadline => start.dateOnly.addDays(-1);
  bool canChange(DateTime now) =>
      status == OrderStatus.active && !now.dateOnly.isAfter(changeDeadline);

  /// `Min, 27 Des 2026 · 14:00–16:00`
  String get scheduleLabel => '${start.shortLabel} · $timeRange';
  String get timeRange => timeRangeFrom(start);
}

/// `14:00–16:00`
String timeRangeFrom(DateTime start) =>
    '${start.timeLabel}–${start.add(const Duration(hours: sessionHours)).timeLabel}';
