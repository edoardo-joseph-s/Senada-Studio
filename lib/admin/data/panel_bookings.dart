import '../../data/sample_studios.dart';
import '../../models/dates.dart';
import '../../models/order.dart';
import '../../models/studio.dart';

extension PanelStudioName on Studio {
  /// Cabang Senada Studio dibedakan lewat nama cabangnya.
  String get panelName => name == 'Senada Studio' ? branchName! : name;
  String get slug => slugOf(panelName);
}

/// `Melodi Hub` jadi `melodi-hub`, untuk alamat halaman.
String slugOf(String name) => name.toLowerCase().replaceAll(' ', '-');

/// Pesanan di aplikasi ditambah data yang cuma dilihat panel.
class PanelBooking extends Order {
  PanelBooking({
    required super.code,
    required super.studio,
    required super.room,
    required super.start,
    required super.status,
    required this.customer,
    super.note,
    super.paidAt,
    DateTime? bookedAt,
    this.checkedInAt,
    List<TeamNote>? notes,
  }) : bookedAt = bookedAt ?? paidAt!,
       notes = notes ?? [];

  final String customer;
  final DateTime bookedAt;
  DateTime? checkedInAt;
  DateTime? noShowAt;

  /// Catatan tim Senada, tidak terlihat penyewa.
  final List<TeamNote> notes;

  String get email =>
      '${customer.split(' ').first.toLowerCase()}@email.example';
  DateTime get end => start.add(const Duration(hours: sessionHours));
  DateTime get lateLimit => start.add(const Duration(minutes: 15));
  bool get isPlaying => status == OrderStatus.active && checkedInAt != null;
  String get statusLabel => isPlaying ? 'Sedang Main' : status.label;

  /// `Room 1 · Deluxe`
  String get shortRoom => '$room · ${studio.room.replaceAll(' Room', '')}';

  bool matches(String query) {
    final text = query.trim().toLowerCase();
    return [
      code,
      customer,
      email,
      studio.panelName,
    ].any((value) => value.toLowerCase().contains(text));
  }
}

/// Jam buka semua studio.
/// shortcut: jadwal dan blokir jam belum mengikuti jam buka per studio.
/// Sambungkan kalau ada studio yang buka di luar jam ini.
const openHour = 10;
const closeHour = 22;

/// Jam yang ditutup studio supaya tidak bisa dipesan.
class RoomBlock {
  const RoomBlock(this.studio, this.room, this.from, this.to, this.reason);

  /// Alamat studionya, mis. `akustika-space`.
  final String studio;
  final String room;
  final DateTime from;
  final DateTime to;
  final String reason;

  String get hours => '${from.timeLabel}–${to.timeLabel}';
}

class TeamNote {
  const TeamNote(this.text, this.author, this.time);

  final String text;
  final String author;
  final DateTime time;
}

enum RefundStatus {
  waiting('Menunggu'),
  needsAccount('Menunggu rekening'),
  sent('Selesai'),
  failed('Gagal kirim');

  const RefundStatus(this.label);

  final String label;
}

class PanelRefund {
  PanelRefund(
    this.booking, {
    required this.reason,
    required this.amount,
    required this.cancelledAt,
    required this.due,
    required this.status,
    this.account,
    this.sentAt,
    this.sentBy,
  });

  final PanelBooking booking;
  final String reason;
  final int amount;
  final DateTime cancelledAt;
  final DateTime due;
  RefundStatus status;
  RefundAccount? account;
  DateTime? sentAt;
  String? sentBy;

  /// Refund cuma boleh dikirim ke rekening atas nama penyewanya sendiri.
  bool get accountMatches =>
      account?.owner.toLowerCase() == booking.customer.toLowerCase();
}

// shortcut: libur nasional belum dihitung. Pakai kalender libur kalau batas
// kirimnya harus tepat.
DateTime addWorkdays(DateTime from, int days) {
  var date = from.dateOnly;
  while (days > 0) {
    date = date.addDays(1);
    if (date.weekday <= DateTime.friday) days--;
  }
  return date;
}

/// Pencairan satu mitra untuk satu minggu sesi.
class Payout {
  Payout(
    this.partner,
    this.detail, {
    required this.studio,
    required this.sessions,
    required this.gross,
    required this.bank,
    this.held = false,
  });

  final String partner;
  final String detail;
  final String studio;
  final int sessions;
  final int gross;
  String bank;

  String get slug => slugOf(studio);

  /// Ditahan karena rekeningnya belum cocok.
  bool held;
  bool approved = false;

  int commission(int percent) => gross * percent ~/ 100;
  int net(int percent) => gross - commission(percent);
}

/// Pendapatan satu studio dalam satu minggu, Senin sampai Minggu.
class StudioWeek {
  const StudioWeek(this.start, this.sessions);

  final DateTime start;

  /// Jumlah sesi dan total sewanya per tipe room.
  final Map<String, (int, int)> sessions;

  DateTime get end => start.addDays(6);
  DateTime get paidOn => start.addDays(7);
  String get label => dateRangeLabel(start, end);
  int get gross => sessions.values.fold(0, (sum, type) => sum + type.$2);
}

/// Minggu sebelumnya di Akustika Space.
final akustikaWeeks = [
  StudioWeek(DateTime(2026, 12, 14), const {
    'Deluxe': (22, 6600000),
    'VIP': (8, 3600000),
  }),
  StudioWeek(DateTime(2026, 12, 7), const {
    'Deluxe': (19, 5700000),
    'VIP': (8, 3600000),
  }),
  StudioWeek(DateTime(2026, 11, 30), const {
    'Deluxe': (15, 4500000),
    'VIP': (6, 2700000),
  }),
];

typedef PastPayout = ({
  String week,
  int partners,
  int amount,
  DateTime sentAt,
  String by,
});

const payoutWeek = '21–27 Des 2026';
final payoutDate = DateTime(2026, 12, 28);

List<Payout> samplePayouts() => [
  Payout(
    'Akustika Music Group',
    'Akustika Space',
    studio: 'Akustika Space',
    sessions: 33,
    gross: 11400000,
    bank: 'Bank •••• 213',
  ),
  Payout(
    'Gema Studio',
    'Kelola sendiri',
    studio: 'Gema Studio',
    sessions: 26,
    gross: 6240000,
    bank: 'Bank •••• 214',
  ),
  Payout(
    'Irama Space',
    'Kelola sendiri',
    studio: 'Irama Space',
    sessions: 21,
    gross: 5460000,
    bank: 'Bank •••• 215',
  ),
  Payout(
    'Ruang Nada Studio',
    'Kelola sendiri',
    studio: 'Ruang Nada Studio',
    sessions: 19,
    gross: 4180000,
    bank: 'Bank •••• 216',
  ),
  Payout(
    'Melodi Hub',
    'Kelola sendiri',
    studio: 'Melodi Hub',
    sessions: 14,
    gross: 2800000,
    bank: 'Bank •••• 217',
    held: true,
  ),
];

final pastPayouts = <PastPayout>[
  (
    week: '14–20 Des 2026',
    partners: 5,
    amount: 24030000,
    sentAt: DateTime(2026, 12, 21),
    by: 'Reza Maulana',
  ),
  (
    week: '7–13 Des 2026',
    partners: 5,
    amount: 22518000,
    sentAt: DateTime(2026, 12, 14),
    by: 'Reza Maulana',
  ),
  (
    week: '30 Nov–6 Des 2026',
    partners: 4,
    amount: 19404000,
    sentAt: DateTime(2026, 12, 7),
    by: 'Ayu Lestari',
  ),
];

/// Angka harian semua studio. Booking contoh di bawah cuma sebagian kecilnya.
typedef DayStats = ({DateTime date, int bookings, int paid, int amount});

final dayStats = <DayStats>[
  for (final (index, bookings) in const [
    21, 19, 23, 28, 40, 47, 35, 20, 22, 24, 29, 41, 49, 36, //
    23, 20, 25, 30, 42, 50, 37, 22, 21, 24, 22, 27, 31, 45, 52, 38,
  ].indexed)
    (
      date: DateTime(2026, 11, 28 + index),
      bookings: bookings,
      paid: bookings - 3,
      amount: index == 29 ? 11842500 : (bookings - 3) * 338000,
    ),
];

/// Slot terisi hari ini per studio: terisi, lalu semua slotnya.
const slotsToday = {
  'Gema Studio': (8, 12),
  'Irama Space': (7, 12),
  'Akustika Space': (10, 18),
  'Ruang Nada Studio': (5, 12),
  'Melodi Hub': (4, 12),
};

List<PanelBooking> sampleBookings() {
  final akustika = SampleStudios.akustika;
  final vip = akustika.withRoom('VIP Room', 225000);
  final bintaro = SampleStudios.bintaro.withRoom('Deluxe Room', 150000);
  final kemang = SampleStudios.kemang.withRoom('Regular Room', 120000);
  PanelBooking book(
    String code,
    String customer,
    Studio studio,
    int room,
    DateTime start,
    OrderStatus status,
    DateTime time, {
    bool paid = true,
    bool checkedIn = false,
    String note = '',
    List<TeamNote>? notes,
  }) => PanelBooking(
    code: code,
    customer: customer,
    studio: studio,
    room: 'Room $room',
    start: start,
    status: status,
    bookedAt: time,
    paidAt: paid ? time : null,
    checkedInAt: checkedIn || status == OrderStatus.done ? start : null,
    note: note,
    notes: notes,
  );
  DateTime dec(int day, int hour, [int minute = 0]) =>
      DateTime(2026, 12, day, hour, minute);
  const active = OrderStatus.active;
  const done = OrderStatus.done;
  const unpaid = OrderStatus.unpaid;
  const cancelled = OrderStatus.cancelled;

  return [
    book(
      'SND-2712-091',
      'Nadia Putri',
      SampleStudios.gema,
      2,
      dec(27, 19),
      unpaid,
      dec(27, 13, 38),
      paid: false,
    ),
    book(
      'SND-2712-084',
      'Raka Pratama',
      akustika,
      1,
      dec(27, 14),
      active,
      dec(27, 9, 43),
      note:
          'Kami bawa 2 gitar sendiri. Tolong siapkan 1 stand mic tambahan ya.',
      notes: [
        TeamNote(
          'Permintaan stand mic sudah diteruskan ke studio.',
          'Ayu Lestari',
          dec(27, 10, 12),
        ),
      ],
    ),
    book(
      'SND-2712-079',
      'Dimas Aditya',
      SampleStudios.irama,
      1,
      dec(27, 18),
      active,
      dec(27, 11, 2),
    ),
    book(
      'SND-2712-071',
      'Salsa Amalia',
      SampleStudios.ruangNada,
      1,
      dec(27, 10),
      done,
      dec(27, 8, 15),
    ),
    book(
      'SND-2812-015',
      'Bayu Nugroho',
      SampleStudios.melodi,
      1,
      dec(28, 16),
      active,
      dec(27, 12, 57),
    ),
    book(
      'SND-2912-027',
      'Citra Maharani',
      bintaro,
      1,
      dec(29, 13),
      active,
      dec(26, 20, 16),
    ),
    book(
      'SND-3012-112',
      'Raka Pratama',
      SampleStudios.kemang,
      3,
      dec(30, 19),
      cancelled,
      dec(25, 10, 12),
    ),
    book(
      'SND-3112-130',
      'Fajar Ramadhan',
      akustika,
      2,
      dec(31, 15),
      active,
      dec(27, 13, 21),
    ),
    book(
      'SND-1412-019',
      'Raka Pratama',
      bintaro,
      1,
      dec(14, 15),
      done,
      dec(12, 10, 5),
    ),
    book(
      'SND-1012-008',
      'Raka Pratama',
      kemang,
      2,
      dec(10, 13),
      OrderStatus.expired,
      dec(9, 20, 11),
      paid: false,
    ),
    book(
      'SND-2712-088',
      'Putri Ananda',
      SampleStudios.irama,
      2,
      dec(27, 20),
      OrderStatus.checking,
      dec(27, 12, 40),
      paid: false,
    ),
    book(
      'SND-2712-052',
      'Ardi Wijaya',
      akustika,
      1,
      dec(27, 10),
      done,
      dec(26, 19, 52),
    ),
    book(
      'SND-2712-060',
      'Maya Lestari',
      akustika,
      1,
      dec(27, 12),
      active,
      dec(26, 19, 31),
      checkedIn: true,
    ),
    book(
      'SND-2712-066',
      'Kevin Halim',
      akustika,
      1,
      dec(27, 18),
      active,
      dec(26, 17, 20),
    ),
    book(
      'SND-2712-055',
      'Sari Anggraini',
      akustika,
      2,
      dec(27, 10),
      done,
      dec(26, 16, 5),
    ),
    book(
      'SND-2712-074',
      'Dewi Kartika',
      akustika,
      2,
      dec(27, 15),
      active,
      dec(26, 15, 38),
    ),
    book(
      'SND-2712-081',
      'Tegar Saputra',
      akustika,
      2,
      dec(27, 20),
      active,
      dec(26, 14, 12),
    ),
    book(
      'SND-2712-057',
      'Rio Febrian',
      vip,
      3,
      dec(27, 11),
      done,
      dec(26, 13, 9),
    ),
    book(
      'SND-2712-063',
      'Putra Mahesa',
      vip,
      3,
      dec(27, 13),
      active,
      dec(26, 12, 44),
      checkedIn: true,
    ),
    book(
      'SND-2712-077',
      'Laras Wening',
      vip,
      3,
      dec(27, 19),
      active,
      dec(26, 11, 30),
    ),
    book(
      'SND-2612-038',
      'Yusuf Hidayat',
      akustika,
      1,
      dec(26, 20),
      OrderStatus.noShow,
      dec(25, 18, 22),
    ),
    book(
      'SND-2612-030',
      'Intan Permata',
      akustika,
      2,
      dec(26, 16),
      cancelled,
      dec(24, 21, 10),
    ),
    book(
      'SND-2612-033',
      'Gilang Ramadhan',
      akustika,
      1,
      dec(26, 13),
      done,
      dec(25, 9, 40),
    ),
    book(
      'SND-2612-035',
      'Nisa Aulia',
      vip,
      3,
      dec(26, 18),
      done,
      dec(25, 11, 5),
    ),
    book(
      'SND-2812-031',
      'Yoga Saputra',
      SampleStudios.irama,
      2,
      dec(28, 19),
      unpaid,
      dec(27, 13, 37),
      paid: false,
    ),
    book(
      'SND-2912-040',
      'Sinta Dewi',
      SampleStudios.gema,
      1,
      dec(29, 10),
      unpaid,
      dec(27, 13, 36),
      paid: false,
    ),
    book(
      'SND-2912-022',
      'Sinta Dewi',
      SampleStudios.gema,
      1,
      dec(29, 13),
      cancelled,
      dec(25, 20, 2),
    ),
    book(
      'SND-2812-019',
      'Yoga Saputra',
      bintaro,
      2,
      dec(28, 10),
      cancelled,
      dec(24, 8, 50),
    ),
    book(
      'SND-2812-044',
      'Raka Pratama',
      SampleStudios.irama,
      1,
      dec(28, 19),
      cancelled,
      dec(24, 19, 5),
    ),
    book(
      'SND-2512-031',
      'Dimas Aditya',
      SampleStudios.irama,
      2,
      dec(25, 15),
      cancelled,
      dec(21, 16, 45),
    ),
    book(
      'SND-2012-041',
      'Raka Pratama',
      vip,
      3,
      dec(20, 19),
      done,
      dec(18, 13, 20),
    ),
    book(
      'SND-0612-022',
      'Raka Pratama',
      kemang,
      2,
      dec(6, 13),
      OrderStatus.noShow,
      dec(5, 10, 30),
    ),
    book(
      'SND-2811-063',
      'Raka Pratama',
      bintaro,
      1,
      DateTime(2026, 11, 28, 15),
      cancelled,
      DateTime(2026, 11, 25, 19, 30),
    ),
    book(
      'SND-2611-044',
      'Citra Maharani',
      SampleStudios.gema,
      1,
      DateTime(2026, 11, 26, 18),
      cancelled,
      DateTime(2026, 11, 22, 12, 15),
    ),
    // Sesi lain minggu ini di Akustika Space.
    for (final (index, (day, room, hour, customer)) in const [
      (21, 1, 13, 'Anisa Rahayu'),
      (21, 3, 19, 'Rama Wijaya'),
      (22, 1, 16, 'Fitri Handayani'),
      (22, 2, 19, 'Joko Susilo'),
      (23, 1, 10, 'Ayu Permata'),
      (23, 2, 15, 'Galang Pratama'),
      (23, 3, 20, 'Rizky Maulana'),
      (24, 1, 11, 'Siti Nurhaliza'),
      (24, 1, 18, 'Hafiz Ramadhan'),
      (24, 2, 13, 'Vina Oktavia'),
      (24, 3, 16, 'Aldo Prakoso'),
      (25, 1, 14, 'Raka Pratama'),
      (25, 1, 19, 'Tania Putri'),
      (25, 2, 10, 'Rendi Kurnia'),
      (25, 3, 12, 'Wahyu Hidayat'),
      (25, 3, 20, 'Melati Sari'),
      (26, 1, 10, 'Bagus Pranata'),
      (26, 2, 11, 'Mira Handayani'),
      (26, 2, 18, 'Arya Nugraha'),
      (26, 3, 14, 'Tasya Amelia'),
      (28, 1, 13, 'Arif Setiawan'),
      (28, 1, 19, 'Dinda Safira'),
      (28, 2, 16, 'Reno Akbar'),
      (28, 3, 10, 'Lia Marlina'),
    ].indexed)
      book(
        'SND-${day}12-${201 + index}',
        customer,
        room == 3 ? vip : akustika,
        room,
        dec(day, hour),
        day < 27 ? done : active,
        dec(day - 2, 12 + index % 8, index * 2),
      ),
  ];
}

List<PanelRefund> sampleRefunds(List<PanelBooking> bookings) {
  PanelRefund refund(
    String code,
    String reason,
    int amount,
    DateTime cancelledAt,
    DateTime due,
    RefundStatus status, {
    String? bank,
    String number = '1234567890',
    DateTime? sentAt,
    String? by,
  }) {
    final booking = bookings.firstWhere((b) => b.code == code);
    return PanelRefund(
      booking,
      reason: reason,
      amount: amount,
      cancelledAt: cancelledAt,
      due: due,
      status: status,
      account: bank == null
          ? null
          : RefundAccount(bank: bank, number: number, owner: booking.customer),
      sentAt: sentAt,
      sentBy: by,
    );
  }

  DateTime dec(int day, [int hour = 0, int minute = 0]) =>
      DateTime(2026, 12, day, hour, minute);
  return [
    refund(
      'SND-3012-112',
      'Jadwal berubah',
      499500,
      dec(27, 10, 5),
      DateTime(2027, 1, 6),
      RefundStatus.waiting,
      bank: 'BCA',
    ),
    refund(
      'SND-2912-022',
      'Salah pilih tanggal atau jam',
      266400,
      dec(27, 8, 30),
      DateTime(2027, 1, 6),
      RefundStatus.waiting,
      bank: 'BNI',
      number: '0098123477',
    ),
    refund(
      'SND-2812-019',
      'Ketemu studio lain',
      333000,
      dec(25, 11, 32),
      DateTime(2027, 1, 5),
      RefundStatus.waiting,
      bank: 'Mandiri',
      number: '1370004455',
    ),
    refund(
      'SND-2812-044',
      'Studio tutup atau alat rusak',
      295600,
      dec(26, 15, 20),
      DateTime(2027, 1, 6),
      RefundStatus.needsAccount,
    ),
    refund(
      'SND-2612-030',
      'Jadwal berubah',
      333000,
      dec(25, 9, 15),
      DateTime(2027, 1, 5),
      RefundStatus.needsAccount,
    ),
    refund(
      'SND-2512-031',
      'Jadwal berubah',
      288600,
      dec(22, 19, 48),
      dec(31),
      RefundStatus.failed,
      bank: 'BRI',
      number: '0021998877',
    ),
    refund(
      'SND-2811-063',
      'Jadwal berubah',
      333000,
      DateTime(2026, 11, 26, 9),
      dec(7),
      RefundStatus.sent,
      bank: 'BCA',
      sentAt: dec(3),
      by: 'Ayu Lestari',
    ),
    refund(
      'SND-2611-044',
      'Salah pilih tanggal atau jam',
      266400,
      DateTime(2026, 11, 24, 17),
      dec(3),
      RefundStatus.sent,
      bank: 'BCA',
      number: '7712003344',
      sentAt: dec(1),
      by: 'Reza Maulana',
    ),
  ];
}
