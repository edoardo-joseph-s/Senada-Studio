import 'dates.dart';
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

  Pricing get pricing => Pricing(studio.pricePerHour);
  String get roomLabel => '${studio.room} · $room';
  String get timeRange => timeRangeFrom(start);
}

/// `14:00–16:00`
String timeRangeFrom(DateTime start) =>
    '${start.timeLabel}–${start.add(const Duration(hours: sessionHours)).timeLabel}';
