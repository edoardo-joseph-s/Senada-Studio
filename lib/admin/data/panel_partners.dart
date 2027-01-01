import '../../data/sample_studios.dart';
import '../../models/studio.dart';
import 'panel_bookings.dart';

class PanelRoom {
  PanelRoom(
    this.name,
    this.type,
    this.price, {
    this.capacity = 6,
    this.size = '5 × 4 m',
    this.open = true,
  });

  String name;

  /// Mis. `Deluxe`.
  String type;
  int price;
  int capacity;
  String size;
  bool open;
}

enum AccountStatus { ok, checking, rejected }

/// Rekening pencairan satu mitra.
class PartnerAccount {
  PartnerAccount(
    this.label, {
    this.status = AccountStatus.ok,
    this.previous,
    this.holder = '',
  });

  String label;
  String? previous;
  String holder;
  AccountStatus status;
}

class PanelStudio {
  PanelStudio(
    this.info, {
    required this.partner,
    required this.manager,
    required this.rooms,
    required this.account,
    this.published = true,
  });

  final Studio info;

  /// Perusahaannya, atau `Kelola sendiri`.
  final String partner;
  final String manager;
  final List<PanelRoom> rooms;
  final PartnerAccount account;

  /// Sudah tampil di aplikasi.
  bool published;

  /// Terisi kalau studionya sedang dinonaktifkan.
  String? offReason;

  String get name => info.panelName;
  String get slug => info.slug;
  bool get selfManaged => partner == 'Kelola sendiri';
  int? get lowestPrice => rooms.isEmpty
      ? null
      : rooms.map((room) => room.price).reduce((a, b) => a < b ? a : b);
  String get ratingLabel => info.reviewCount == 0
      ? 'Belum ada'
      : '${info.rating.toString().replaceAll('.', ',')} (${info.reviewCount})';
}

List<PanelStudio> sampleStudios() {
  PanelStudio own(
    Studio info,
    String manager,
    String account, {
    PartnerAccount? partnerAccount,
  }) => PanelStudio(
    info,
    partner: 'Kelola sendiri',
    manager: manager,
    rooms: [
      for (final room in ['Room 1', 'Room 2'])
        PanelRoom(room, 'Regular', info.pricePerHour, capacity: info.capacity),
    ],
    account: partnerAccount ?? PartnerAccount(account),
  );
  return [
    PanelStudio(
      SampleStudios.akustika,
      partner: 'Akustika Music Group',
      manager: 'Bagas Wirawan',
      rooms: [
        PanelRoom('Room 1', 'Deluxe', 150000),
        PanelRoom('Room 2', 'Deluxe', 150000),
        PanelRoom('Room 3', 'VIP', 225000, size: '6 × 5 m'),
      ],
      account: PartnerAccount('Bank •••• 213'),
    ),
    own(SampleStudios.gema, 'Gema Prasetyo', 'Bank •••• 214'),
    own(SampleStudios.irama, 'Irma Suryani', 'Bank •••• 215'),
    own(SampleStudios.ruangNada, 'Rudi Hartanto', 'Bank •••• 216'),
    own(
      SampleStudios.melodi,
      'Melani Hartono',
      '',
      partnerAccount: PartnerAccount(
        'Mandiri •••• 217',
        previous: 'BCA •••• 880',
        holder: 'Melani Hartono',
        status: AccountStatus.checking,
      ),
    ),
    PanelStudio(
      SampleStudios.bintaro,
      partner: 'Senada Studio',
      manager: 'Ayu Lestari',
      rooms: [
        PanelRoom('Room 1', 'Deluxe', 150000, capacity: 4),
        PanelRoom('Room 2', 'Deluxe', 150000, capacity: 4),
      ],
      account: PartnerAccount('Bank •••• 101'),
    ),
    PanelStudio(
      SampleStudios.kemang,
      partner: 'Senada Studio',
      manager: 'Ayu Lestari',
      rooms: [
        PanelRoom('Room 1', 'Regular', 120000),
        PanelRoom('Room 2', 'Regular', 120000),
        PanelRoom('Room 3', 'VIP', 225000, capacity: 8),
      ],
      account: PartnerAccount('Bank •••• 101'),
    ),
    // Cabang yang belum diisi.
    PanelStudio(
      const Studio(
        name: 'Akustika Loft',
        room: 'Deluxe Room',
        area: 'Palmerah',
        distanceKm: 0,
        pricePerHour: 0,
        rating: 0,
        photo: 'assets/images/home/gema_studio.jpg',
        address: 'Jl. Palmerah Utara No. 12, Palmerah, Jakarta Barat',
      ),
      partner: 'Akustika Music Group',
      manager: 'Bagas Wirawan',
      rooms: [],
      account: PartnerAccount('Bank •••• 213'),
      published: false,
    ),
  ];
}

enum ApplicationStatus { review, needsFix, approved, rejected }

/// Pendaftaran studio baru yang diperiksa tim Senada.
class StudioApplication {
  StudioApplication({
    required this.name,
    required this.area,
    required this.manager,
    required this.address,
    required this.rooms,
    required this.pricePerHour,
    required this.submittedAt,
    this.categories = const {'Rehearsal', 'Podcast'},
    this.photos = 4,
    Set<String>? checked,
  }) : checked = checked ?? {};

  static const identity = 'Identitas pengelola cocok';
  static const addressCheck = 'Alamat dan titik peta benar';
  static const photoCheck = 'Foto minimal 6 dan sesuai room';
  static const accountCheck = 'Nama rekening sama dengan pengelola';
  static const checks = [identity, addressCheck, photoCheck, accountCheck];

  String name;
  String area;
  String manager;
  String address;
  String rooms;
  int pricePerHour;
  Set<String> categories;
  int photos;
  DateTime submittedAt;
  final Set<String> checked;
  ApplicationStatus status = ApplicationStatus.review;

  /// Yang diminta diperbaiki, dan pesan atau alasan dari tim.
  List<String> fixes = [];
  String message = '';

  bool get waiting =>
      status == ApplicationStatus.review ||
      status == ApplicationStatus.needsFix;
}

List<StudioApplication> sampleApplications() => [
  StudioApplication(
    name: 'Harmoni Lab',
    area: 'Palmerah',
    manager: 'Tono Wibowo',
    address: 'Jl. Palmerah Barat No. 21',
    rooms: '2 Regular, 1 Deluxe',
    pricePerHour: 110000,
    submittedAt: DateTime(2026, 12, 25, 11, 20),
    checked: {StudioApplication.identity, StudioApplication.addressCheck},
  ),
  StudioApplication(
    name: 'Studio Kala',
    area: 'Kemang',
    manager: 'Kalila Putri',
    address: 'Jl. Bangka Raya No. 8',
    rooms: '2 Regular',
    pricePerHour: 125000,
    submittedAt: DateTime(2026, 12, 26, 16, 5),
  ),
];

class PanelUser {
  PanelUser(
    this.name,
    this.email, {
    this.via = 'Email',
    DateTime? joined,
    this.verified = true,
    this.blockReason,
    this.blockedBy,
  }) : joined = joined ?? DateTime(2026, 9, 14);

  final String name;
  final String email;
  final String via;
  final DateTime joined;
  final bool verified;

  /// Terisi kalau akunnya diblokir.
  String? blockReason;
  String? blockedBy;

  String get status => blockReason != null
      ? 'Diblokir'
      : verified
      ? 'Aktif'
      : 'Belum verifikasi';
}

List<PanelUser> sampleUsers(List<PanelBooking> bookings) {
  final users = [
    PanelUser(
      'Raka Pratama',
      'raka@email.example',
      via: 'Google',
      joined: DateTime(2026, 6, 6),
    ),
    PanelUser('Nadia Putri', 'nadia@email.example'),
    PanelUser('Dimas Aditya', 'dimas@email.example'),
    PanelUser('Salsa Amalia', 'salsa@email.example', via: 'Google'),
    PanelUser('Citra Maharani', 'citra@email.example'),
    PanelUser('Bayu Nugroho', 'bayu@email.example', via: 'Google'),
    PanelUser(
      'Hendra Kusuma',
      'hendra@email.example',
      joined: DateTime(2026, 12, 27),
      verified: false,
    ),
    PanelUser(
      'Lukman Hakim',
      'lukman@email.example',
      blockReason: 'Promosi berulang di ulasan',
      blockedBy: 'Tika Rahma, 21 Des 2026',
    ),
  ];
  final known = {for (final user in users) user.email};
  return [
    ...users,
    for (final booking in bookings)
      if (known.add(booking.email)) PanelUser(booking.customer, booking.email),
  ];
}

const deletedAccounts = [
  ('Akun #1207', 'Studio yang dicari nggak ada', '26 Des 2026', false),
  ('Akun #0984', 'Jarang dipakai', '23 Des 2026', true),
  ('Akun #1130', 'Mau bikin akun baru', '19 Des 2026', true),
];
const leaveReasons = {
  'Jarang dipakai': 11,
  'Studio yang dicari nggak ada': 8,
  'Mau bikin akun baru': 4,
  'Alasan lain': 3,
};

class PanelReview {
  PanelReview({
    required this.author,
    required this.studio,
    required this.room,
    required this.date,
    required this.stars,
    required this.text,
    this.report,
    this.fromOwner = false,
    this.reply,
  });

  final String author;
  final String studio;
  final String room;
  final DateTime date;
  final int stars;
  final String text;

  /// Alasan dilaporkan, mis. `3 laporan · Promosi`.
  String? report;
  bool fromOwner;
  bool hidden = false;
  String? reply;
}

List<PanelReview> sampleReviews() => [
  PanelReview(
    author: 'Lukman Hakim',
    studio: 'Melodi Hub',
    room: 'Regular Room',
    date: DateTime(2026, 12, 19),
    stars: 1,
    text:
        'Jangan ke sini, mending chat nomor saya aja, ada studio lebih murah '
        '08xx-xxxx-xxxx.',
    report: '3 laporan · Promosi',
  ),
  PanelReview(
    author: 'Salsa Amalia',
    studio: 'Akustika Space',
    room: 'Deluxe Room',
    date: DateTime(2026, 12, 6),
    stars: 3,
    text: 'Alatnya oke, tapi ruang tunggunya sempit kalau lagi ramai.',
    report: 'Dilaporkan pemilik',
    fromOwner: true,
  ),
  PanelReview(
    author: 'Raka Pratama',
    studio: 'Akustika Space',
    room: 'Deluxe Room',
    date: DateTime(2026, 12, 25),
    stars: 5,
    text:
        'Akustik ruangannya mantap, kedap suara banget. Drum dan ampli '
        'terawat dengan baik, AC juga dingin.',
  ),
  PanelReview(
    author: 'Nadia Putri',
    studio: 'Akustika Space',
    room: 'Deluxe Room',
    date: DateTime(2026, 12, 20),
    stars: 5,
    text:
        'Operator ramah dan sangat membantu waktu setup mic. Ruangannya '
        'bersih dan nyaman buat latihan band.',
  ),
];
