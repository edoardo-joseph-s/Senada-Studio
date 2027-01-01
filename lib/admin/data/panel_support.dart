enum TicketStatus {
  open('Belum dibalas'),
  progress('Diproses'),
  done('Selesai');

  const TicketStatus(this.label);

  final String label;
}

const supportHandlers = [
  'Ditangani Ayu',
  'Ditangani Tika',
  'Belum ada petugas',
];

/// Pesan dari Hubungi Kami di aplikasi.
class SupportTicket {
  SupportTicket({
    required this.name,
    required this.email,
    required this.title,
    required this.text,
    required this.time,
    this.code,
    this.status = TicketStatus.open,
    List<String>? replies,
  }) : replies = replies ?? [];

  final String name;
  final String email;
  final String title;
  final String text;
  final DateTime time;

  /// Booking yang ditanyakan.
  final String? code;
  TicketStatus status;
  String handler = supportHandlers.first;
  final List<String> replies;

  String get firstName => name.split(' ').first;
}

List<SupportTicket> sampleTickets() => [
  SupportTicket(
    name: 'Yoga Saputra',
    email: 'yoga@email.example',
    title: 'Refund saya kok belum masuk?',
    text:
        'Saya batalin booking SND-2812-019 tanggal 25 Desember, tapi uangnya '
        'belum balik.',
    time: DateTime(2026, 12, 27, 0, 32),
    code: 'SND-2812-019',
  ),
  SupportTicket(
    name: 'Nadia Putri',
    email: 'nadia@email.example',
    title: 'QR nggak mau kebaca di aplikasi bank',
    text: 'Udah coba dua kali, kodenya nggak kebaca di aplikasi bank saya.',
    time: DateTime(2026, 12, 27, 12, 40),
    code: 'SND-2712-091',
  ),
  SupportTicket(
    name: 'Citra Maharani',
    email: 'citra@email.example',
    title: 'Bisa tambah stand mic?',
    text: 'Kami berlima dan butuh 2 stand mic tambahan buat hari Selasa.',
    time: DateTime(2026, 12, 27, 13),
    code: 'SND-2912-027',
  ),
  SupportTicket(
    name: 'Hendra Kusuma',
    email: 'hendra@email.example',
    title: 'Email verifikasi nggak masuk',
    text: 'Udah daftar dari tadi tapi email verifikasinya belum masuk juga.',
    time: DateTime(2026, 12, 27, 13, 28),
  ),
  SupportTicket(
    name: 'Fajar Ramadhan',
    email: 'fajar@email.example',
    title: 'Boleh bawa alat sendiri?',
    text: 'Mau bawa pedalboard sama ampli sendiri, boleh nggak?',
    time: DateTime(2026, 12, 27, 11, 36),
    code: 'SND-3112-130',
    status: TicketStatus.progress,
    replies: ['Halo Fajar, kami tanya dulu ke studionya ya.'],
  ),
  SupportTicket(
    name: 'Salsa Amalia',
    email: 'salsa@email.example',
    title: 'Struk pembayaran',
    text: 'Boleh minta struk buat laporan kantor?',
    time: DateTime(2026, 12, 26, 15, 10),
    code: 'SND-2712-071',
    status: TicketStatus.done,
    replies: ['Halo Salsa, struknya sudah dikirim ke emailmu.'],
  ),
];

/// Balasan siap pakai; sapaannya ditambahkan otomatis.
const readyReplies = {
  'Refund sedang diproses':
      'refund kamu lagi diproses dan masuk ke rekening paling lama 7 hari '
      'kerja sejak dibatalkan.',
  'Cara mengubah jadwal':
      'buka Detail Pesanan, terus pencet Ubah Jadwal. Jadwal bisa diubah '
      'maksimal H-1 sebelum sesi.',
  'QR kedaluwarsa':
      'kode QR cuma berlaku 5 menit. Kamu bisa pesan ulang selama slotnya '
      'belum diambil orang lain.',
  'Email verifikasi belum masuk':
      'emailnya sudah kami kirim ulang. Cek juga folder spam, ya.',
};

/// Aturan yang berlaku untuk booking baru.
/// shortcut: cuma tersimpan di panel, aplikasi mobile masih memakai angka di
/// `order.dart`. Sambungkan saat aturannya diambil dari backend.
class PanelRules {
  PanelRules(this.numbers, this.choices, {this.sameDayRefund = false});

  factory PanelRules.sample() => PanelRules(
    {serviceFee: 5000, appFee: 2000, tax: 11, commission: 10},
    {for (final entry in options.entries) entry.key: entry.value.first},
  );

  factory PanelRules.from(PanelRules other) => PanelRules(
    {...other.numbers},
    {...other.choices},
    sameDayRefund: other.sameDayRefund,
  );

  static const serviceFee = 'Biaya layanan';
  static const appFee = 'Biaya aplikasi';
  static const tax = 'PPN';
  static const commission = 'Komisi dari studio';
  static const schedule = 'Jadwal';
  static const counted = {
    'Setiap Senin': 'Senin–Minggu sebelumnya',
    'Setiap Kamis': 'Kamis–Rabu sebelumnya',
  };
  static const options = {
    'Batas bayar QRIS': ['5 menit', '10 menit', '15 menit'],
    'Lama satu sesi': ['2 jam', '1 jam', '3 jam'],
    'Batas ubah atau batal': ['H-1', 'H-2', 'H-3'],
    'Batas telat': ['15 menit', '30 menit'],
    'Paling jauh bisa dipesan': ['7 hari ke depan', '14 hari ke depan'],
    schedule: ['Setiap Senin', 'Setiap Kamis'],
  };

  final Map<String, int> numbers;
  final Map<String, String> choices;
  bool sameDayRefund;

  static const fees = [serviceFee, appFee];
  static bool isPercent(String name) => name == tax || name == commission;
  static int max(String name) => isPercent(name) ? 100 : 100000;

  /// Nilai yang aman dihitung, juga saat kolomnya lagi kosong.
  int safe(String name) => numbers[name]!.clamp(0, max(name));

  ({int tax, int total, int commission}) priceOf(int rent) {
    final taxed = rent * safe(tax) ~/ 100;
    return (
      tax: taxed,
      total: fees.fold(rent + taxed, (sum, fee) => sum + safe(fee)),
      commission: rent * safe(commission) ~/ 100,
    );
  }
}
