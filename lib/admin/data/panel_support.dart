import '../../models/dates.dart';

enum TicketStatus {
  open('Belum dibalas', 'belum_dibalas'),
  progress('Diproses', 'diproses'),
  done('Selesai', 'selesai');

  const TicketStatus(this.label, this.key);

  final String label;

  /// Namanya di server.
  final String key;
}

/// Percakapan dari Hubungi Kami di aplikasi.
class SupportTicket {
  SupportTicket.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      name = json['nama'],
      email = json['email'] ?? '',
      title = json['topik'],
      time = wib(json['diubah']),
      code = json['kode'],
      status = TicketStatus.values.firstWhere((s) => s.key == json['status']),
      handler = json['petugas'],
      messages = [
        for (final message in json['pesan'])
          (
            author: message['dari'] == 'tim'
                ? '${message['nama']} (tim Senada)'
                : message['nama'] ?? json['nama'],
            text: message['teks'],
            at: wib(message['pada']),
          ),
      ];

  final String id;
  final String name;
  final String email;
  final String title;

  /// Terakhir ada pesan.
  final DateTime time;

  /// Booking yang ditanyakan.
  final String? code;
  final TicketStatus status;

  /// Yang terakhir membalas.
  final String? handler;
  final List<({String author, String text, DateTime at})> messages;

  String get firstName => name.split(' ').first;
}

/// Balasan siap pakai; sapaannya ditambahkan otomatis.
const readyReplies = {
  'Refund sedang diproses':
      'refund kamu lagi diproses dan masuk ke rekening paling lama 7 hari '
      'kerja sejak dibatalkan.',
  'Cara mengubah jadwal':
      'buka Detail Pesanan, terus pencet Ubah Jadwal selama belum lewat batas '
      'ubahnya.',
  'QR kedaluwarsa':
      'kode QR cuma berlaku beberapa menit. Kamu bisa pesan ulang selama '
      'slotnya belum diambil orang lain.',
  'Email verifikasi belum masuk':
      'pencet Kirim Ulang di aplikasi, terus cek juga folder spam, ya.',
};

/// Aturan yang berlaku untuk booking baru.
class PanelRules {
  PanelRules._(this.numbers, this.choices, this.sameDayRefund);

  PanelRules.fromJson(Map<String, dynamic> json)
    : this._(
        {
          for (final MapEntry(:key, :value) in _numbers.entries)
            key: json[value],
        },
        {
          for (final MapEntry(:key, :value) in _choices.entries)
            key: json[value.$1],
        },
        json['refundHariSama'],
      );

  factory PanelRules.from(PanelRules other) =>
      PanelRules._({...other.numbers}, {...other.choices}, other.sameDayRefund);

  static const serviceFee = 'Biaya layanan';
  static const appFee = 'Biaya aplikasi';
  static const tax = 'PPN';
  static const commission = 'Komisi dari studio';
  static const session = 'Lama satu sesi';
  static const change = 'Batas ubah atau batal';
  static const fees = [serviceFee, appFee];

  /// Namanya di server.
  static const _numbers = {
    serviceFee: 'biayaLayanan',
    appFee: 'biayaAplikasi',
    tax: 'ppn',
    commission: 'komisi',
  };
  static const _choices = {
    'Batas bayar QRIS': ('batasBayarMenit', [5, 10, 15]),
    session: ('durasiJam', [1, 2, 3]),
    change: ('batasUbahHari', [1, 2, 3]),
    'Batas telat': ('batasTelatMenit', [15, 30]),
    'Paling jauh bisa dipesan': ('maksHari', [7, 14, 30]),
  };

  final Map<String, int> numbers;
  final Map<String, int> choices;
  bool sameDayRefund;

  Map<String, Object> get json => {
    for (final MapEntry(:key, :value) in _numbers.entries) value: numbers[key]!,
    for (final MapEntry(:key, :value) in _choices.entries)
      value.$1: choices[key]!,
    'refundHariSama': sameDayRefund,
  };

  /// Pilihan untuk [name] beserta tulisannya, termasuk yang sedang dipakai.
  Map<String, int> optionsOf(String name) => {
    for (final value in {
      ..._choices[name]!.$2,
      choices[name]!,
    }.toList()..sort())
      label(name, value): value,
  };

  static String label(String name, int value) => switch (_choices[name]!.$1) {
    'durasiJam' => '$value jam',
    'batasUbahHari' => 'H-$value',
    'maksHari' => '$value hari ke depan',
    _ => '$value menit',
  };

  static bool isPercent(String name) => name == tax || name == commission;
  static int max(String name) => isPercent(name) ? 100 : 100000;

  /// Nilai yang aman dihitung, juga saat kolomnya lagi kosong.
  int safe(String name) => numbers[name]!.clamp(0, max(name));

  ({int tax, int total, int commission}) priceOf(int rent) {
    final taxed = (rent * safe(tax) / 100).round();
    return (
      tax: taxed,
      total: fees.fold(rent + taxed, (sum, fee) => sum + safe(fee)),
      commission: (rent * safe(commission) / 100).round(),
    );
  }
}
