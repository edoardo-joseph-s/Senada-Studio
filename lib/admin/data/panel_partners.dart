import '../../models/dates.dart';
import '../../models/studio.dart' show hourLabel;
import 'panel_gear.dart';

class PanelRoom {
  PanelRoom(
    this.name,
    this.type,
    this.price, {
    this.id,
    this.capacity = 0,
    this.size = '',
    this.open = true,
    this.gear = const [],
  });

  PanelRoom.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      name = json['nama'],
      type = json['tipe'],
      price = json['harga'],
      capacity = json['kapasitas'],
      size = json['ukuran'],
      open = json['dibuka'],
      gear = [for (final gear in json['alat'] ?? []) Gear.fromJson(gear)];

  /// Kosong selama belum tersimpan.
  final String? id;
  final String name;

  /// Mis. `Deluxe`.
  final String type;
  final int price;
  final int capacity;
  final String size;
  final bool open;
  final List<Gear> gear;

  Map<String, Object?> get json => {
    'id': ?id,
    'nama': name,
    'tipe': type,
    'harga': price,
    'kapasitas': capacity,
    'ukuran': size,
    'dibuka': open,
  };
}

/// Jam buka per kelompok hari, kuncinya sama dengan di server.
typedef OpenHours = Map<String, (int, int)>;

const dayGroups = {
  'seninKamis': 'Senin–Kamis',
  'jumat': 'Jumat',
  'akhirPekan': 'Sabtu–Minggu',
};

OpenHours _hours(Map<String, dynamic>? json) => {
  for (final MapEntry(:key, :value) in (json ?? const {}).entries)
    key: (value[0], value[1]),
};

Map<String, List<int>> hoursJson(OpenHours hours) => {
  for (final MapEntry(:key, :value) in hours.entries) key: [value.$1, value.$2],
};

/// Jam buka dan tutup dari tulisan `10:00–22:00`, `null` kalau tidak terbaca.
(int, int)? parseHours(String text) {
  final match = RegExp(r'^(\d{1,2})[.:]00\s*[-–]\s*(\d{1,2})[.:]00$')
      .firstMatch(text.trim());
  if (match == null) return null;
  final (open, close) = (int.parse(match[1]!), int.parse(match[2]!));
  return open < close && open <= 22 && close <= 24 ? (open, close) : null;
}

String hoursText((int, int) hours) =>
    '${hourLabel(hours.$1)}–${hourLabel(hours.$2)}';

int? _lowestPrice(List<PanelRoom> rooms) => rooms.isEmpty
    ? null
    : rooms.map((room) => room.price).reduce((a, b) => a < b ? a : b);

class PanelStudio {
  PanelStudio.fromJson(this.id, Map<String, dynamic> json)
    : name = json['nama'],
      manager = json['pengelola'] ?? '',
      area = json['area'],
      city = json['kota'],
      address = json['alamat'],
      about = json['tentang'],
      photos = [...json['foto']],
      rooms = [for (final room in json['rooms']) PanelRoom.fromJson(room)],
      categories = {...json['kategori']},
      facilities = {...json['fasilitas']},
      rules = [...json['aturanStudio']],
      whatsapp = json['whatsapp'] ?? '',
      phone = json['telepon'] ?? '',
      hours = _hours(json['jamBuka']),
      published = json['aktif'],
      offReason = json['alasanNonaktif'],
      starCounts = [
        for (var star = 5; star > 0; star--) json['rating']?['$star'] ?? 0,
      ],
      _rating = (json['rating']?['rata'] as num?)?.toDouble(),
      _reviews = json['rating']?['jumlah'];

  final String id;
  final String name;
  final String manager;
  final String area;
  final String city;
  final String address;
  final String about;
  final List<String> photos;
  final List<PanelRoom> rooms;
  final Set<String> categories;
  final Set<String> facilities;
  final List<String> rules;
  final String whatsapp;
  final String phone;
  final OpenHours hours;

  /// Tampil di aplikasi dan bisa dipesan.
  final bool published;

  /// Terisi kalau studionya dinonaktifkan tim Senada.
  final String? offReason;

  /// Jumlah ulasan dari bintang 5 sampai bintang 1. Cuma ada di panel studio;
  /// tim Senada menerima rata-ratanya saja.
  final List<int> starCounts;
  final double? _rating;
  final int? _reviews;

  int get reviewCount => _reviews ?? starCounts.fold(0, (sum, n) => sum + n);
  double? get rating {
    if (_reviews != null || reviewCount == 0) return _rating;
    final stars = [
      for (final (index, count) in starCounts.indexed) (5 - index) * count,
    ].fold(0, (sum, n) => sum + n);
    return (stars / reviewCount * 10).round() / 10;
  }

  String get ratingLabel => reviewCount == 0
      ? 'Belum ada'
      : '${rating.toString().replaceAll('.', ',')} ($reviewCount)';

  String hoursLabel(String group) => switch (hours[group]) {
    final range? => hoursText(range),
    null => 'Belum diisi',
  };

  (int, int) hoursOn(DateTime day) =>
      hours[day.weekday <= 4
          ? 'seninKamis'
          : day.weekday == 5
          ? 'jumat'
          : 'akhirPekan'] ??
      (0, 24);

  int? get lowestPrice => _lowestPrice(rooms);
  PanelRoom? room(String id) => rooms.where((r) => r.id == id).firstOrNull;
}

/// Rekening pencairan baru yang perlu diperiksa tim Senada.
class AccountCheck {
  AccountCheck.fromJson(Map<String, dynamic> json)
    : studioId = json['studioId'],
      bank = json['bank'],
      number = json['nomor'],
      owner = json['nama'],
      manager = json['pengelola'] ?? '',
      previous = json['lama'] == null
          ? null
          : '${json['lama']['bank']} ${json['lama']['nomor']}',
      sentAt = wib(json['diajukanPada']);

  final String studioId;
  final String bank;
  final String number;
  final String owner;
  final String manager;
  final String? previous;
  final DateTime sentAt;
}

/// Rekening yang sedang diisi.
class AccountDraft {
  AccountDraft([Map<String, dynamic>? json])
    : bank = json?['bank'] ?? _choose,
      number = json?['nomor'] ?? '',
      owner = json?['nama'] ?? '';

  static const _choose = 'Pilih bank';
  static const banks = [
    _choose,
    'BCA',
    'BNI',
    'BRI',
    'Mandiri',
    'BSI',
    'GoPay',
    'DANA',
  ];

  String bank;
  String number;
  String owner;

  String? get bankProblem => bank == _choose ? 'Wajib diisi.' : null;
  String? get numberProblem => number.isEmpty
      ? 'Wajib diisi.'
      : RegExp(r'^\d{8,20}$').hasMatch(number)
      ? null
      : 'Nomor rekening 8–20 angka.';
  String? get ownerProblem => owner.trim().isEmpty ? 'Wajib diisi.' : null;
  bool get valid =>
      bankProblem == null && numberProblem == null && ownerProblem == null;

  Map<String, String> get json => {
    'bank': bank,
    'nomor': number,
    'nama': owner.trim(),
  };
}

enum ApplicationStatus { draft, review, needsFix, approved, rejected }

/// Pendaftaran studio baru, dari isian mitra sampai diperiksa tim Senada.
class StudioApplication {
  StudioApplication.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      email = json['email'],
      manager = json['pengelola'] ?? '',
      name = json['nama'],
      area = json['area'],
      city = json['kota'],
      about = json['tentang'],
      address = json['alamat'],
      whatsapp = json['whatsapp'],
      hours = switch (_hours(json['jamBuka']).values.firstOrNull) {
        final range? => hoursText(range),
        null => '',
      },
      location = json['lat'] == null ? '' : '${json['lat']}, ${json['lng']}',
      categories = {...json['kategori']},
      facilities = {...json['fasilitas']},
      rooms = [for (final room in json['rooms']) PanelRoom.fromJson(room)],
      photos = [...json['foto']],
      idPhoto = json['fotoKtp'],
      bank = AccountDraft(json['rekening']),
      submittedAt = json['diajukanPada'] == null
          ? null
          : wib(json['diajukanPada']),
      reviewedAt = json['diperiksaPada'] == null
          ? null
          : wib(json['diperiksaPada']),
      checked = {...json['dicek']},
      status = switch (json['status']) {
        'ditinjau' => ApplicationStatus.review,
        'perlu_perbaikan' => ApplicationStatus.needsFix,
        'disetujui' => ApplicationStatus.approved,
        'ditolak' => ApplicationStatus.rejected,
        _ => ApplicationStatus.draft,
      },
      fixes = [...json['perbaikan']],
      message = json['pesan'] ?? '',
      studioId = json['studioId'];

  static const identity = 'Identitas pengelola cocok';
  static const addressCheck = 'Alamat dan titik peta benar';
  static const photoCheck = 'Foto minimal 6 dan sesuai room';
  static const accountCheck = 'Nama rekening sama dengan pengelola';
  static const checks = [identity, addressCheck, photoCheck, accountCheck];

  static const minPhotos = 6;

  /// Yang bisa diminta diperbaiki, dan langkah isiannya.
  static const fixSteps = {
    'Tambah foto room': 1,
    'Verifikasi rekening': 2,
    'Perbarui alamat': 0,
  };

  final String id;

  /// Akun yang mendaftarkan.
  final String email;
  String manager;
  String name;
  String area;
  String city;
  String about;
  String address;
  String whatsapp;
  String hours;

  /// Titik peta seperti yang disalin dari Google Maps, mis. `-6.2, 106.78`.
  String location;
  final Set<String> categories;
  final Set<String> facilities;
  final List<PanelRoom> rooms;
  final List<String> photos;
  String? idPhoto;
  final AccountDraft bank;

  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final Set<String> checked;
  final ApplicationStatus status;

  /// Yang diminta diperbaiki, dan pesan atau alasan dari tim.
  final List<String> fixes;
  final String message;

  /// Terisi setelah disetujui.
  final String? studioId;

  bool get waiting =>
      status == ApplicationStatus.review ||
      status == ApplicationStatus.needsFix;

  /// Masih bisa diubah pemiliknya.
  bool get editable =>
      status == ApplicationStatus.draft || status == ApplicationStatus.needsFix;

  /// `2 Regular, 1 Deluxe`
  String get roomSummary => [
    for (final type in {for (final room in rooms) room.type})
      '${rooms.where((room) => room.type == type).length} $type',
  ].join(', ');

  int get lowestPrice => _lowestPrice(rooms) ?? 0;
  (int, int)? get hoursRange => parseHours(hours);

  /// Lintang dan bujur, `null` kalau tulisannya tidak terbaca.
  (double, double)? get point {
    final parts = location.split(',').map((p) => double.tryParse(p.trim()));
    return switch (parts.toList()) {
      [final lat?, final lng?] when lat.abs() <= 90 && lng.abs() <= 180 => (
        lat,
        lng,
      ),
      _ => null,
    };
  }

  /// Isian yang belum benar tidak ikut dikirim, supaya sisanya tetap tersimpan.
  Map<String, Object?> get json => {
    'nama': name.trim(),
    'pengelola': manager.trim(),
    'tentang': about.trim(),
    'alamat': address.trim(),
    'area': area.trim(),
    'kota': city,
    'whatsapp': whatsapp.trim(),
    if (hoursRange case final range?)
      'jamBuka': hoursJson({for (final group in dayGroups.keys) group: range}),
    if (point case (final lat, final lng)) ...{'lat': lat, 'lng': lng},
    'kategori': [...categories],
    'fasilitas': [...facilities],
    'rooms': [for (final room in rooms) room.json],
    'foto': photos,
    'fotoKtp': idPhoto,
    if (bank.valid) 'rekening': bank.json,
  };
}

class PanelUser {
  PanelUser.fromJson(Map<String, dynamic> json)
    : uid = json['uid'],
      name = json['nama'],
      email = json['email'],
      phone = json['noHp'] ?? '',
      joined = wib(json['dibuat']),
      blockReason = json['diblokir']?['alasan'],
      blockedBy = json['diblokir'] == null
          ? null
          : '${json['diblokir']['oleh']}, '
                '${wib(json['diblokir']['pada']).dateLabel}';

  final String uid;
  final String name;
  final String email;
  final String phone;
  final DateTime joined;

  /// Terisi kalau akunnya diblokir.
  final String? blockReason;
  final String? blockedBy;

  String get status => blockReason == null ? 'Aktif' : 'Diblokir';
}

class PanelReview {
  PanelReview.fromJson(Map<String, dynamic> json)
    : code = json['kode'],
      uid = json['uid'],
      author = json['nama'],
      studioId = json['studioId'],
      studio = json['studioNama'],
      room = '${json['tipe']} Room',
      date = wib(json['dibuat']),
      stars = json['bintang'],
      text = json['teks'],
      photos = [...json['foto']],
      reply = json['balasan']?['teks'],
      reported = json['dilaporkan'] ?? false,
      hidden = json['disembunyikan'] != null,
      reports = [
        for (final report in json['laporan'] ?? [])
          (by: '${report['pelapor']}', reason: '${report['alasan']}'),
      ];

  /// Kode booking yang diulas.
  final String code;
  final String? uid;
  final String author;
  final String studioId;
  final String studio;
  final String room;
  final DateTime date;
  final int stars;
  final String text;
  final List<String> photos;
  final String? reply;
  final bool reported;
  final bool hidden;
  final List<({String by, String reason})> reports;

  bool get fromOwner => reports.any((r) => r.by.startsWith('studio:'));

  /// Alasan dilaporkan, mis. `3 laporan · Promosi`.
  String get reportLabel =>
      '${reports.length} laporan · '
      '${{for (final report in reports) report.reason}.join(', ')}';
}
