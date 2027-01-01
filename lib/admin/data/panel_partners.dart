import '../../data/sample_details.dart';
import '../../data/sample_studios.dart';
import '../../models/dates.dart';
import '../../models/studio.dart';
import 'panel_bookings.dart';
import 'panel_gear.dart';

const samplePhotos = [
  'assets/images/home/akustika_space.png',
  'assets/images/home/gema_studio.jpg',
  'assets/images/home/irama_space.jpg',
  'assets/images/home/ruang_nada.jpg',
  'assets/images/home/melodi_hub.jpg',
];

class PanelRoom {
  PanelRoom(
    this.name,
    this.type,
    this.price, {
    this.capacity = 6,
    this.size = '5 × 4 m',
    this.open = true,
    this.categories = const {'Rehearsal', 'Recording'},
    List<Gear>? gear,
  }) : gear = gear ?? [];

  String name;

  /// Mis. `Deluxe`.
  String type;
  int price;
  int capacity;
  String size;
  bool open;
  Set<String> categories;
  final List<Gear> gear;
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
    this.starCounts = const [0, 0, 0, 0, 0],
  }) : about = published ? _sampleAbout : '',
       photos = published
           ? [
               for (var i = 0; i < 7; i++)
                 samplePhotos[(samplePhotos.indexOf(info.photo) + i) %
                     samplePhotos.length],
             ]
           : [];

  static const _sampleAbout =
      'Ruangan 5 × 4 m ber-AC. Sudah ada drum set, 2 speaker, mic vokal, dan '
      'gitar listrik, jadi tinggal colok dan main. Ada operator yang bantu '
      'setup alat.';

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

  /// Jumlah ulasan dari bintang 5 sampai bintang 1.
  final List<int> starCounts;

  String about;
  List<String> photos;
  late String address = info.address;
  late Set<String> facilities = {...info.facilities};
  String rules = SampleDetails.rules.join('\n');
  String whatsapp = '0812-xxxx-xxxx';
  String phone = '0812-xxxx-xxxx';

  /// Jam buka dan tutup, `null` kalau tutup seharian.
  Map<String, (int, int)?> hours = {
    for (final day in _days) day: (openHour, closeHour),
  };
  static const _days = ['Senin–Kamis', 'Jumat', 'Sabtu–Minggu'];

  String hoursLabel(String day) => switch (hours[day]) {
    (final open, final close) => '$open:00–$close:00',
    null => 'Tutup',
  };

  bool isOpen(DateTime from, DateTime to) {
    final day =
        _days[from.weekday <= 4
            ? 0
            : from.weekday - 4 > 1
            ? 2
            : 1];
    return switch (hours[day]) {
      (final open, final close) =>
        !from.isBefore(from.dateOnly.add(Duration(hours: open))) &&
            !to.isAfter(from.dateOnly.add(Duration(hours: close))),
      null => false,
    };
  }

  /// Yang harus diisi sebelum studionya tampil di aplikasi.
  List<String> get missing => [
    if (about.isEmpty) 'tentang studio',
    if (rooms.isEmpty) 'room',
    if (photos.length < StudioApplication.minPhotos)
      'minimal ${StudioApplication.minPhotos} foto',
  ];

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
        PanelRoom('Room 1', 'Deluxe', 150000, gear: sampleGear()),
        PanelRoom(
          'Room 2',
          'Deluxe',
          150000,
          gear: sampleGear(ampInService: true),
        ),
        PanelRoom('Room 3', 'VIP', 225000, size: '6 × 5 m', gear: sampleGear()),
      ],
      account: PartnerAccount('Bank •••• 213'),
      starCounts: const [118, 7, 3, 0, 0],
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

/// Rekening yang sedang diisi.
class AccountDraft {
  static const _choose = 'Pilih bank';
  static const banks = [_choose, 'BCA', 'BNI', 'BRI', 'Mandiri', 'BSI'];

  String bank = banks.first;
  String number = '';
  String owner = '';

  String? get bankProblem => bank == _choose ? 'Wajib diisi.' : null;
  String? get numberProblem => number.isEmpty
      ? 'Wajib diisi.'
      : RegExp(r'^\d{8,16}$').hasMatch(number)
      ? null
      : 'Nomor rekening 8–16 angka.';
  String? get ownerProblem => owner.trim().isEmpty ? 'Wajib diisi.' : null;
  bool get valid =>
      bankProblem == null && numberProblem == null && ownerProblem == null;

  /// `BCA •••• 4321`
  String get masked => '$bank •••• ${number.substring(number.length - 4)}';
}

enum ApplicationStatus { draft, review, needsFix, approved, rejected }

/// Pendaftaran studio baru, dari isian mitra sampai diperiksa tim Senada.
class StudioApplication {
  StudioApplication({
    required this.email,
    required this.submittedAt,
    this.manager = '',
    this.name = '',
    this.area = '',
    this.about = '',
    this.address = '',
    this.whatsapp = '',
    this.hours = '',
    this.idPhoto = false,
    this.status = ApplicationStatus.draft,
    Set<String>? categories,
    Set<String>? facilities,
    List<PanelRoom>? rooms,
    List<String>? photos,
    Set<String>? checked,
  }) : categories = categories ?? {},
       facilities = facilities ?? {},
       rooms = rooms ?? [],
       photos = photos ?? [],
       checked = checked ?? {};

  static const identity = 'Identitas pengelola cocok';
  static const addressCheck = 'Alamat dan titik peta benar';
  static const photoCheck = 'Foto minimal 6 dan sesuai room';
  static const accountCheck = 'Nama rekening sama dengan pengelola';
  static const checks = [identity, addressCheck, photoCheck, accountCheck];

  static const minPhotos = 6;

  /// Yang bisa diminta diperbaiki, dan langkah isiannya.
  static const fixSteps = {
    'Tambah 2 foto room': 1,
    'Verifikasi rekening': 2,
    'Perbarui alamat': 0,
  };

  /// Akun yang mendaftarkan.
  final String email;
  String manager;
  String name;
  String area;
  String about;
  String address;
  String whatsapp;
  String hours;
  final Set<String> categories;
  final Set<String> facilities;
  final List<PanelRoom> rooms;
  final List<String> photos;
  bool idPhoto;
  final bank = AccountDraft();

  DateTime submittedAt;
  DateTime? reviewedAt;
  final Set<String> checked;
  ApplicationStatus status;

  /// Yang diminta diperbaiki, dan pesan atau alasan dari tim.
  List<String> fixes = [];
  String message = '';

  /// Pemiliknya sudah membuka panel setelah disetujui.
  bool opened = false;

  bool get waiting =>
      status == ApplicationStatus.review ||
      status == ApplicationStatus.needsFix;

  /// `2 Regular, 1 Deluxe`
  String get roomSummary => [
    for (final type in {for (final room in rooms) room.type})
      '${rooms.where((room) => room.type == type).length} $type',
  ].join(', ');

  int get lowestPrice => rooms.isEmpty
      ? 0
      : rooms.map((room) => room.price).reduce((a, b) => a < b ? a : b);

  /// Jam buka dan tutup, `null` kalau tulisannya tidak terbaca.
  (int, int)? get hoursRange {
    final match = RegExp(r'^(\d{1,2})[.:]00\s*[-–]\s*(\d{1,2})[.:]00$')
        .firstMatch(hours.trim());
    if (match == null) return null;
    final (open, close) = (int.parse(match[1]!), int.parse(match[2]!));
    return open >= openHour && close <= closeHour && open < close
        ? (open, close)
        : null;
  }
}

List<StudioApplication> sampleApplications() => [
  StudioApplication(
      email: 'tono@email.example',
      name: 'Harmoni Lab',
      area: 'Palmerah',
      manager: 'Tono Wibowo',
      about: 'Studio latihan dan podcast ber-AC, dekat Stasiun Palmerah.',
      address: 'Jl. Palmerah Barat No. 21',
      whatsapp: '0812-xxxx-xxxx',
      hours: '10:00–22:00',
      categories: {'Rehearsal', 'Podcast'},
      facilities: {'AC', 'Wi-Fi'},
      rooms: [
        PanelRoom('Room 1', 'Regular', 110000, capacity: 4),
        PanelRoom('Room 2', 'Regular', 110000, capacity: 4),
        PanelRoom('Room 3', 'Deluxe', 150000),
      ],
      photos: samplePhotos.take(4).toList(),
      idPhoto: true,
      submittedAt: DateTime(2026, 12, 25, 11, 20),
      status: ApplicationStatus.review,
      checked: {StudioApplication.identity, StudioApplication.addressCheck},
    )
    ..bank.bank = 'BCA'
    ..bank.number = '0011223344'
    ..bank.owner = 'Tono Wibowo',
  StudioApplication(
    email: 'kalila@email.example',
    name: 'Studio Kala',
    area: 'Kemang',
    manager: 'Kalila Putri',
    address: 'Jl. Bangka Raya No. 8',
    hours: '10:00–22:00',
    categories: {'Rehearsal', 'Podcast'},
    facilities: {'AC', 'Wi-Fi'},
    rooms: [
      PanelRoom('Room 1', 'Regular', 125000, capacity: 4),
      PanelRoom('Room 2', 'Regular', 125000, capacity: 4),
    ],
    photos: samplePhotos.take(4).toList(),
    submittedAt: DateTime(2026, 12, 26, 16, 5),
    status: ApplicationStatus.review,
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
    this.photos = const [],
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
  final List<String> photos;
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
    reply: 'Makasih, Raka! Sampai ketemu di sesi berikutnya.',
    photos: samplePhotos.sublist(1, 3),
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
    reply: 'Makasih, Nadia. Salamnya kami sampaikan ke operator.',
  ),
];
