import '../../models/dates.dart';
import '../../models/order.dart';

/// Pesanan seperti yang dilihat panel. Isinya tergantung siapa yang melihat:
/// studio tidak menerima email, rincian biaya, dan refund.
class PanelBooking {
  PanelBooking.fromJson(Map<String, dynamic> json)
    : code = json['kode'],
      customer = json['nama'],
      email = json['email'] ?? '',
      phone = json['noHp'] ?? '',
      uid = json['uid'],
      studioId = json['studioId'] ?? '',
      studio = json['studioNama'] ?? '',
      studioPhoto = json['studioFoto'],
      city = json['kota'] ?? '',
      roomId = json['roomId'] ?? '',
      room = json['roomNama'],
      type = json['tipe'],
      start = wib(json['mulai']),
      end = wib(json['selesai']),
      note = json['catatan'] ?? '',
      status = OrderStatus.parse(json),
      bookedAt = json['dibuat'] == null ? null : wib(json['dibuat']),
      paidAt = json['dibayarPada'] == null ? null : wib(json['dibayarPada']),
      lateLimit = json['batasTelat'] != null
          ? wib(json['batasTelat'])
          : wib(
              json['mulai'],
            ).add(Duration(minutes: json['aturan']?['batasTelatMenit'] ?? 15)),
      total = json['total'] ?? json['rincian']?['total'] ?? 0,
      rent = json['sewa'] ?? json['rincian']?['sewa'] ?? 0,
      serviceFee = json['rincian']?['biayaLayanan'] ?? 0,
      appFee = json['rincian']?['biayaAplikasi'] ?? 0,
      tax = json['rincian']?['ppn'] ?? 0,
      taxPercent = json['aturan']?['ppn'] ?? 0,
      commission = json['komisi'] ?? json['rincian']?['komisi'] ?? 0,
      received = json['diterima'] ?? 0,
      payoutDate = DateTime.tryParse(json['dicairkan'] ?? ''),
      reportedArrival = json['laporanDatang'] != null,
      latePayment = json['bayarTelat'] == null
          ? null
          : (
              id: '${json['bayarTelat']['id']}',
              amount: json['bayarTelat']['jumlah'],
              at: wib(json['bayarTelat']['pada']),
            ),
      refund = json['refund'] == null
          ? null
          : PanelRefund.fromJson(json['refund']),
      notes = [
        for (final note in json['catatanTim'] ?? [])
          (text: note['teks'], author: note['nama'], time: wib(note['pada'])),
      ],
      history = [
        for (final step in json['riwayat'] ?? [])
          (title: step['judul'], by: step['oleh'], time: wib(step['pada'])),
      ];

  final String code;
  final String customer;
  final String email;
  final String phone;
  final String? uid;
  final String studioId;
  final String studio;
  final String? studioPhoto;
  final String city;
  final String roomId;

  /// Mis. `Room 1`.
  final String room;

  /// Mis. `Deluxe`.
  final String type;
  final DateTime start;
  final DateTime end;
  final String note;
  final OrderStatus status;
  final DateTime? bookedAt;
  final DateTime? paidAt;

  /// Lewat dari sini penyewa boleh ditandai tidak datang.
  final DateTime lateLimit;
  final int total;
  final int rent;
  final int serviceFee;
  final int appFee;
  final int tax;
  final int taxPercent;

  /// Potongan Senada, dan yang diterima studio.
  final int commission;
  final int received;
  final DateTime? payoutDate;

  /// Penyewa yang ditandai tidak datang melapor kalau sebenarnya datang.
  final bool reportedArrival;

  /// Uang yang masuk setelah batas bayar lewat.
  final ({String id, int amount, DateTime at})? latePayment;
  final PanelRefund? refund;

  /// Catatan tim Senada, tidak terlihat penyewa.
  final List<({String text, String author, DateTime time})> notes;
  final List<({String title, String? by, DateTime time})> history;

  bool get isPlaying => status == OrderStatus.playing;
  int get hours => end.difference(start).inHours;
  String get roomLabel => '$type Room · $room';

  /// `Room 1 · Deluxe`
  String get shortRoom => '$room · $type';
  String get timeRange => timeRangeOf(start, hours);
  String get scheduleLabel => '${start.shortLabel} · $timeRange';

  /// Booking yang jamnya tidak bisa diambil orang lain.
  bool get holdsSlot =>
      status == OrderStatus.unpaid || status == OrderStatus.active || isPlaying;

  /// Room-nya dipakai atau sudah dipakai, termasuk kalau penyewa tidak datang.
  bool get takesRoom =>
      holdsSlot || status == OrderStatus.done || status == OrderStatus.noShow;

  bool matches(String query) {
    final text = query.trim().toLowerCase();
    return [
      code,
      customer,
      email,
      studio,
    ].any((value) => value.toLowerCase().contains(text));
  }
}

/// Jam yang ditutup studio supaya tidak bisa dipesan.
class RoomBlock {
  const RoomBlock(this.roomId, this.from, this.to, this.reason);

  final String roomId;
  final int from;
  final int to;
  final String reason;
}

/// Sesi dan jam yang ditutup di satu studio pada satu tanggal.
class StudioDay {
  StudioDay.fromJson(Map<String, dynamic> json)
    : sessions = [
        for (final session in json['sesi']) PanelBooking.fromJson(session),
      ]..sort((a, b) => a.start.compareTo(b.start)),
      blocks = _blocks(json['ditutup']);

  final List<PanelBooking> sessions;
  final List<RoomBlock> blocks;

  /// Server mencatat per jam. Yang berurutan dengan alasan sama digabung.
  static List<RoomBlock> _blocks(List<dynamic> hours) {
    final sorted =
        [
          for (final h in hours)
            (
              room: h['roomId'] as String,
              hour: h['jam'] as int,
              why: h['alasan'],
            ),
        ]..sort(
          (a, b) =>
              a.room == b.room ? a.hour - b.hour : a.room.compareTo(b.room),
        );
    final blocks = <RoomBlock>[];
    for (final (:room, :hour, :why) in sorted) {
      final last = blocks.lastOrNull;
      if (last != null &&
          last.roomId == room &&
          last.to == hour &&
          last.reason == why) {
        blocks.last = RoomBlock(room, last.from, hour + 1, why);
      } else {
        blocks.add(RoomBlock(room, hour, hour + 1, why));
      }
    }
    return blocks;
  }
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
  PanelRefund.fromJson(Map<String, dynamic> json)
    : reason = json['alasan'] ?? '',
      amount = json['jumlah'],
      cancelledAt = wib(json['dimintaPada']),
      due = DateTime.tryParse(json['batasKirim'] ?? ''),
      status = switch (json['status']) {
        'menunggu' => RefundStatus.waiting,
        'gagal' => RefundStatus.failed,
        'terkirim' => RefundStatus.sent,
        _ => RefundStatus.needsAccount,
      },
      problem = json['masalah'],
      account = json['rekening'] == null
          ? null
          : RefundAccount(
              bank: json['rekening']['bank'],
              number: json['rekening']['nomor'],
              owner: json['rekening']['nama'],
            ),
      sentAt = json['dikirimPada'] == null ? null : wib(json['dikirimPada']),
      sentBy = json['oleh'];

  final String reason;
  final int amount;
  final DateTime cancelledAt;

  /// Batas kirim, ada setelah rekeningnya diisi dengan benar.
  final DateTime? due;
  final RefundStatus status;

  /// Kenapa ditahan atau gagal dikirim.
  final String? problem;
  final RefundAccount? account;
  final DateTime? sentAt;
  final String? sentBy;
}

/// Sewa satu studio yang siap dicairkan.
class Payout {
  Payout.fromJson(Map<String, dynamic> json)
    : studioId = json['studioId'],
      studio = json['studioNama'],
      sessions = json['sesi'],
      gross = json['sewa'],
      commission = json['komisi'],
      deduction = json['potongan'],
      net = json['dibayar'],
      bank = json['rekening'] == null
          ? 'Belum diisi'
          : '${json['rekening']['bank']} •••• ${json['rekening']['akhir']}',
      ready = json['status'] == 'siap',
      nothing = json['status'] == 'nihil';

  final String studioId;
  final String studio;
  final int sessions;
  final int gross;
  final int commission;

  /// Sewa yang terlanjur dicairkan lalu dikembalikan ke penyewa.
  final int deduction;
  final int net;
  final String bank;
  final bool ready;

  /// Potongannya lebih besar, jadi dibawa ke pencairan berikutnya.
  final bool nothing;

  /// Ditahan karena rekeningnya belum ada atau belum cocok.
  bool get held => !ready && !nothing;
}

/// Pencairan yang sudah disetujui.
class PastPayout {
  PastPayout.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      studio = json['studioNama'] ?? '',
      week = dateRangeLabel(
        DateTime.parse(json['dari']),
        DateTime.parse(json['sampai']),
      ),
      amount = json['dibayar'],
      bank =
          '${json['rekening']['bank']} •••• '
          '${json['rekening']['akhir'] ?? _tail(json['rekening']['nomor'])}',
      sentAt = wib(json['dikirimPada']),
      number = json['rekening']['nomor'] ?? '',
      owner = json['rekening']['nama'] ?? '',
      by = json['oleh'] ?? '',
      failed = json['status'] == 'gagal',
      problem = json['alasan'];

  static String _tail(String number) => number.substring(number.length - 3);

  final String id;
  final String studio;
  final String week;
  final int amount;
  final String bank;

  /// Nomor lengkap dan pemiliknya, cuma dikirim ke tim Senada.
  final String number;
  final String owner;
  final DateTime sentAt;
  final String by;
  final bool failed;
  final String? problem;
}

/// Pendapatan satu studio dalam satu minggu, Senin sampai Minggu.
class StudioWeek {
  StudioWeek.fromJson(Map<String, dynamic> json)
    : start = DateTime.parse(json['dari']),
      end = DateTime.parse(json['sampai']),
      sessions = {
        for (final MapEntry(:key, :value)
            in (json['perTipe'] as Map<String, dynamic>).entries)
          key: (value['sesi'], value['sewa']),
      },
      rooms = {...json['perRoom']},
      gross = json['sewa'],
      commission = json['komisi'],
      net = json['diterima'],
      status = json['status'];

  final DateTime start;
  final DateTime end;

  /// Jumlah sesi dan total sewanya per tipe room.
  final Map<String, (int, int)> sessions;

  /// Jumlah sesi per nama room.
  final Map<String, int> rooms;
  final int gross;
  final int commission;
  final int net;

  /// `terkirim`, `menunggu`, `ditahan`, atau `gagal`.
  final String status;

  DateTime get paidOn => start.addDays(7);
  String get label => dateRangeLabel(start, end);
  int get count => sessions.values.fold(0, (sum, type) => sum + type.$1);
}

/// Pendapatan satu studio dalam satu bulan.
class Income {
  Income.fromJson(Map<String, dynamic> json)
    : weeks = [for (final week in json['minggu']) StudioWeek.fromJson(week)],
      gross = json['sewa'],
      commission = json['komisi'],
      net = json['diterima'],
      nextAmount = json['berikutnya']['dibayar'],
      nextSessions = json['berikutnya']['sesi'],
      nextDate = DateTime.parse(json['berikutnya']['dikirim']),
      account = json['rekening'] == null
          ? null
          : (
              label:
                  '${json['rekening']['bank']} •••• '
                  '${json['rekening']['akhir']}',
              owner: json['rekening']['nama'],
              status: switch (json['rekening']['status']) {
                'cocok' => AccountStatus.ok,
                'dicek' => AccountStatus.checking,
                _ => AccountStatus.rejected,
              },
              problem: json['rekening']['alasan'],
            ),
      payouts = [
        for (final payout in json['pencairan']) PastPayout.fromJson(payout),
      ];

  /// Terbaru dulu.
  final List<StudioWeek> weeks;
  final int gross;
  final int commission;
  final int net;
  final int nextAmount;
  final int nextSessions;
  final DateTime nextDate;

  /// Rekening pencairan, kosong kalau belum pernah diisi.
  final ({String label, String owner, AccountStatus status, String? problem})?
  account;
  final List<PastPayout> payouts;
}

enum AccountStatus { ok, checking, rejected }

/// Angka semua studio dalam satu hari.
typedef DayStats = ({DateTime date, int bookings, int paid, int amount});

/// Hitungan per hari dari [from] sampai [to], menurut tanggal sesinya.
List<DayStats> dayStats(
  List<PanelBooking> bookings,
  DateTime from,
  DateTime to,
) => [
  for (var day = from; !day.isAfter(to); day = day.addDays(1))
    () {
      final all = bookings.where((b) => b.start.dateOnly == day).toList();
      final paid = all.where(
        (b) => b.paidAt != null && b.status != OrderStatus.cancelled,
      );
      return (
        date: day,
        bookings: all.length,
        paid: paid.length,
        amount: paid.fold(0, (sum, b) => sum + b.total),
      );
    }(),
];
