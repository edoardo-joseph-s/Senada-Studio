import '../../models/dates.dart';
import '../../pages/help_page.dart';
import '../../pages/legal_page.dart';

/// Halaman aplikasi yang bisa dibuka dari banner atau promo.
const appPages = [
  'Hasil Pencarian',
  'Pesanan',
  'Detail Studio – Gema Studio',
  'Detail Studio – Akustika Space',
  'Detail Studio – Melodi Hub',
];

class PanelBanner {
  PanelBanner({
    required this.id,
    this.title = '',
    this.text = '',
    this.button = '',
    this.page,
    this.photo = 'assets/images/home/banner_slot.jpg',
    this.start,
    this.end,
    this.opened,
    this.on = true,
  });

  final String id;
  String title;
  String text;
  String button;
  String? page;
  String photo;

  /// `null` berarti tampil tanpa batas waktu.
  DateTime? start;
  DateTime? end;
  int? opened;
  bool on;

  String get schedule {
    final (from, to) = (start, end);
    if (from == null) return 'Tanpa batas';
    if (to == null) return 'Mulai ${from.dateLabel}';
    if (from.dateOnly == to.dateOnly) {
      return '${from.dayMonth}, ${from.timeLabel}–${to.timeLabel}';
    }
    final sameMonth = from.month == to.month && from.year == to.year;
    return '${sameMonth ? from.day : from.dayMonth}–${to.dateLabel}';
  }
}

List<PanelBanner> sampleBanners() => [
  PanelBanner(
    id: 'slot-malam',
    title: 'Masih ada slot malam ini',
    text: 'Gema Studio kosong jam 19:00 dan 20:00',
    button: 'Lihat Slot',
    page: 'Detail Studio – Gema Studio',
    start: DateTime(2026, 12, 27, 12),
    end: DateTime(2026, 12, 27, 21),
    opened: 214,
  ),
  PanelBanner(
    id: 'ubah-jadwal',
    title: 'Jadwal kamu berubah?',
    text: 'Ganti jam langsung dari Detail Pesanan sampai H-1',
    button: 'Lihat Pesanan',
    page: 'Pesanan',
    photo: 'assets/images/home/banner_jadwal.jpg',
    opened: 96,
  ),
  PanelBanner(
    id: 'awal-tahun',
    title: 'Latihan awal tahun',
    text: 'Pesan studio buat minggu pertama Januari',
    button: 'Lihat Studio',
    page: 'Hasil Pencarian',
    photo: 'assets/images/home/irama_space.jpg',
    start: DateTime(2027, 1, 1, 9),
    end: DateTime(2027, 1, 7, 21),
    on: false,
  ),
];

class AutoNotice {
  AutoNotice(this.title, this.text, this.when, this.via);

  final String title;
  final String text;
  final String when;
  final String via;
  bool on = true;
}

List<AutoNotice> sampleAutoNotices() => [
  AutoNotice(
    'Pengingat jadwal',
    'Sesi kamu di {studio} mulai jam {jam}',
    '2 jam sebelum sesi',
    'Aplikasi',
  ),
  AutoNotice(
    'Status pembayaran',
    'Pembayaran berhasil / waktu bayar habis',
    'Langsung',
    'Aplikasi, email',
  ),
  AutoNotice(
    'Perubahan dan refund',
    'Jadwal diubah, booking batal, refund masuk',
    'Langsung',
    'Aplikasi, email',
  ),
  AutoNotice(
    'Pengingat ulasan',
    'Gimana sesi kamu di {studio}?',
    '2 jam setelah sesi selesai',
    'Aplikasi',
  ),
];

/// Jumlah pengguna yang mengizinkan promo, untuk tiap pilihan penerima.
const promoEveryone = 612;
const promoRecent = 348;
const promoAreas = {
  'Jakarta Barat': 284,
  'Jakarta Selatan': 171,
  'Tangerang': 96,
};

enum PromoStatus { draft, scheduled, sent }

enum PromoAudience { everyone, area, recent }

class Promo {
  Promo({
    required this.id,
    this.title = '',
    this.text = '',
    this.page,
    this.audience = PromoAudience.everyone,
    String? area,
    DateTime? sendAt,
    this.status = PromoStatus.draft,
    this.opened,
  }) : area = area ?? promoAreas.keys.first,
       sendAt = sendAt ?? DateTime(2027, 1, 2, 10);

  final String id;
  String title;
  String text;
  String? page;
  PromoAudience audience;
  String area;
  DateTime sendAt;
  PromoStatus status;

  /// Persen penerima yang membuka.
  int? opened;

  int get count => switch (audience) {
    PromoAudience.everyone => promoEveryone,
    PromoAudience.area => promoAreas[area]!,
    PromoAudience.recent => promoRecent,
  };
  String get audienceLabel => switch (audience) {
    PromoAudience.everyone => 'Semua ($count)',
    PromoAudience.area => '$area ($count)',
    PromoAudience.recent => 'Booking 90 hari ($count)',
  };
}

List<Promo> samplePromos() => [
  Promo(
    id: 'awal-tahun',
    title: 'Latihan awal tahun',
    text:
        'Studio masih banyak yang kosong 1–7 Januari. Pesan sekarang sebelum '
        'penuh.',
    page: 'Hasil Pencarian',
    status: PromoStatus.scheduled,
  ),
  Promo(
    id: 'libur-natal',
    title: 'Libur Natal, tetap latihan',
    text: 'Akustika Space buka 25 Desember.',
    page: 'Detail Studio – Akustika Space',
    audience: PromoAudience.area,
    sendAt: DateTime(2026, 12, 24, 16),
    status: PromoStatus.sent,
    opened: 31,
  ),
];

class Faq {
  Faq(this.question, this.answer, {this.opened = 0});

  String question;
  String answer;
  final int opened;
  bool on = true;
}

List<Faq> sampleFaqs() {
  const opened = [312, 268, 241, 127, 84];
  return [
    for (final (index, MapEntry(key: question, value: answer))
        in HelpPage.questions.entries.indexed)
      Faq(question, answer, opened: opened[index]),
  ];
}

class Policy {
  Policy(this.slug, this.title, Map<String, String> sections)
    : sections = {...sections};

  final String slug;
  final String title;
  final Map<String, String> sections;
  String version = '0.1';
  DateTime updated = DateTime(2026, 12, 20);
  bool published = false;
}

List<Policy> samplePolicies() => [
  Policy('syarat', 'Syarat & Ketentuan', LegalPage.termsText),
  Policy('privasi', 'Kebijakan Privasi', LegalPage.privacyText),
];

/// Pilihan yang dipakai studio dan saringan aplikasi; `false` disembunyikan.
Map<String, bool> sampleAreas() => {
  for (final area in const [
    'Jakarta Barat',
    'Jakarta Selatan',
    'Tangerang',
    'Jakarta Pusat',
    'Jakarta Timur',
    'Jakarta Utara',
    'Depok',
    'Bekasi',
  ])
    area: true,
};
Map<String, bool> sampleOptions(List<String> names) => {
  for (final name in names) name: true,
};
