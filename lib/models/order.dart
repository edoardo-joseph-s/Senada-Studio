import 'dates.dart';
import 'studio.dart';

enum OrderStatus {
  unpaid('Belum Bayar'),
  checking('Dicek'),
  active('Aktif'),
  playing('Sedang Main'),
  done('Selesai'),
  noShow('Tidak Datang'),
  cancelled('Dibatalkan'),
  expired('Kedaluwarsa');

  const OrderStatus(this.label);

  final String label;

  static OrderStatus parse(Map<String, dynamic> json) =>
      json['bayarTelat']?['status'] == 'dicek'
      ? checking
      : switch (json['status']) {
          'belum_bayar' => unpaid,
          'aktif' => active,
          'sedang_main' => playing,
          'selesai' => done,
          'tidak_datang' => noShow,
          'dibatalkan' => cancelled,
          _ => expired,
        };
}

/// Aturan dan biaya yang diatur tim Senada di panel.
class Rules {
  Rules.fromJson(Map<String, dynamic> json)
    : serviceFee = json['biayaLayanan'],
      appFee = json['biayaAplikasi'],
      taxPercent = json['ppn'],
      payMinutes = json['batasBayarMenit'],
      sessionHours = json['durasiJam'],
      changeDays = json['batasUbahHari'],
      lateMinutes = json['batasTelatMenit'],
      maxDaysAhead = json['maksHari'],
      commission = json['komisi'] ?? 0,
      sameDayRefund = json['refundHariSama'];

  final int serviceFee;
  final int appFee;
  final int taxPercent;
  final int payMinutes;
  final int sessionHours;
  final int changeDays;
  final int lateMinutes;
  final int maxDaysAhead;

  /// Potongan Senada dari sewa, dalam persen.
  final int commission;
  final bool sameDayRefund;

  int commissionOf(int rent) => (rent * commission / 100).round();

  /// Perkiraan sebelum memesan. Angka akhirnya dihitung server.
  Pricing priceOf(int pricePerHour) {
    final rent = pricePerHour * sessionHours;
    final tax = (rent * taxPercent / 100).round();
    return Pricing(
      pricePerHour: pricePerHour,
      hours: sessionHours,
      rent: rent,
      serviceFee: serviceFee,
      appFee: appFee,
      taxPercent: taxPercent,
      tax: tax,
      total: rent + serviceFee + appFee + tax,
    );
  }
}

/// Rincian harga satu sesi.
class Pricing {
  const Pricing({
    required this.pricePerHour,
    required this.hours,
    required this.rent,
    required this.serviceFee,
    required this.appFee,
    required this.taxPercent,
    required this.tax,
    required this.total,
  });

  final int pricePerHour;
  final int hours;
  final int rent;
  final int serviceFee;
  final int appFee;
  final int taxPercent;
  final int tax;
  final int total;

  int get fees => serviceFee + appFee;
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

  Map<String, String> get json => {
    'bank': bank,
    'nomor': number,
    'nama': owner,
  };

  /// `BCA •••• 7890`
  String get masked => '$bank •••• ${number.substring(number.length - 4)}';
  String get label => '$masked a.n. $owner';
}

class Refund {
  Refund.fromJson(Map<String, dynamic> json, {required int paid})
    : amount = json['jumlah'],
      reasonText = json['alasan'] ?? '',
      reason = json['alasan'] == 'Pembayaran telat'
          ? RefundReason.latePayment
          : json['jumlah'] < paid
          ? RefundReason.customer
          : RefundReason.studio,
      account = switch (json['rekening']) {
        final Map account => RefundAccount(
          bank: account['bank'],
          number: account['nomor'],
          owner: account['nama'],
        ),
        _ => null,
      },
      problem = json['status'] == 'ditahan' ? json['masalah'] : null,
      sentAt = json['status'] == 'terkirim' ? wib(json['dikirimPada']) : null;

  final RefundReason reason;
  final String reasonText;
  final int amount;

  /// Kosong selama pemesan belum mengisi rekening.
  final RefundAccount? account;
  final DateTime? sentAt;

  /// Terisi kalau refund ditahan karena data rekeningnya tidak cocok.
  final String? problem;
  bool get onHold => problem != null;
}

class Order {
  Order.fromJson(Map<String, dynamic> json)
    : code = json['kode'],
      studio = Studio(
        id: json['studioId'],
        name: json['studioNama'],
        area: json['area'],
        city: json['kota'],
        address: json['alamat'],
        photos: [?json['studioFoto']],
      ),
      roomId = json['roomId'],
      room = json['roomNama'],
      roomType = '${json['tipe']} Room',
      start = wib(json['mulai']),
      end = wib(json['selesai']),
      note = json['catatan'],
      status = OrderStatus.parse(json),
      payBefore = wib(json['batasBayar']),
      paidAt = json['dibayarPada'] == null ? null : wib(json['dibayarPada']),
      reviewed = json['diulas'] ?? false,
      lateMinutes = json['aturan']['batasTelatMenit'],
      changeDeadline = DateTime.parse(json['batasUbah']),
      canChange = json['bisaUbah'],
      canCancel = json['bisaBatal'],
      checkInQr = json['qrCheckin'],
      reportedArrival = json['laporanDatang'] != null,
      pricing = Pricing(
        pricePerHour: json['rincian']['sewaPerJam'],
        hours: json['aturan']['durasiJam'],
        rent: json['rincian']['sewa'],
        serviceFee: json['rincian']['biayaLayanan'],
        appFee: json['rincian']['biayaAplikasi'],
        taxPercent: json['aturan']['ppn'],
        tax: json['rincian']['ppn'],
        total: json['rincian']['total'],
      ),
      refund = json['refund'] == null
          ? null
          : Refund.fromJson(json['refund'], paid: json['rincian']['total']);

  final String code;
  final Studio studio;
  final String roomId;

  /// Mis. `Room 1`.
  final String room;
  final String roomType;
  final String note;
  final DateTime payBefore;
  final DateTime start;
  final DateTime end;
  final DateTime? paidAt;
  final Refund? refund;
  final bool reviewed;
  final int lateMinutes;
  final Pricing pricing;

  /// Hari terakhir untuk ubah jadwal atau batal.
  final DateTime changeDeadline;
  final bool canChange;
  final bool canCancel;

  /// Isi QR e-ticket, cuma ada selama pesanannya aktif.
  final String? checkInQr;

  /// Penyewa sudah melapor kalau sebenarnya datang.
  final bool reportedArrival;

  /// Jadi kedaluwarsa begitu waktunya habis, tanpa menunggu server.
  OrderStatus status;

  String get roomLabel => '$roomType · $room';
  bool get isPaid => paidAt != null || refund != null;

  /// Dana yang kembali kalau pemesan yang membatalkan.
  int get cancelRefund => pricing.total - pricing.fees;

  /// `Min, 27 Des 2026 · 14:00–16:00`
  String get scheduleLabel => '${start.shortLabel} · $timeRange';
  String get timeRange => timeRangeOf(start, pricing.hours);
}

/// `14:00–16:00`
String timeRangeOf(DateTime start, int hours) =>
    '${start.timeLabel}–${start.add(Duration(hours: hours)).timeLabel}';

/// Jadwal satu studio di satu tanggal.
class DaySchedule {
  DaySchedule.fromJson(Map<String, dynamic> json)
    : open = json['buka'],
      close = json['tutup'],
      hours = json['durasiJam'],
      _rooms = {for (final room in json['rooms']) room['id']: room};

  final int open;
  final int close;

  /// Lama satu sesi.
  final int hours;
  final Map<String, Map<String, dynamic>> _rooms;

  bool isFull(String roomId) => startsOf(roomId).isEmpty;

  /// Jam mulai yang masih kosong.
  List<int> startsOf(String roomId) => [...?_rooms[roomId]?['jamMulai']];

  /// Jam mulai sesi yang memuat [hour], atau `null` kalau tidak ada yang muat.
  /// Jam milik [moving], pesanan yang mau dipindah, dihitung kosong.
  int? sessionStart(String roomId, int hour, {Order? moving}) {
    final room = _rooms[roomId];
    if (room == null) return null;
    final full = {...room['penuh'] as List};
    if (moving != null) {
      for (var h = 0; h < moving.pricing.hours; h++) {
        full.remove(moving.start.hour + h);
      }
    }
    bool free(int start) =>
        start >= open &&
        start + hours <= close &&
        [for (var h = 0; h < hours; h++) start + h]
            .every((h) => !full.contains(h));
    for (var start = hour; start > hour - hours; start--) {
      if (free(start)) return start;
    }
    return null;
  }
}
