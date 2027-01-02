typedef Gear = ({
  String name,
  String brand,
  int count,
  String category,
  bool inService,
});

/// Ruangan yang bisa dipesan, mis. `Room 1`.
class Room {
  Room.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      name = json['nama'],
      type = '${json['tipe']} Room',
      size = json['ukuran'],
      capacity = json['kapasitas'],
      pricePerHour = json['harga'],
      gear = [
        for (final item in json['alat'] ?? [])
          (
            name: item['nama'],
            brand: item['merek'],
            count: item['jumlah'],
            category: item['kategori'],
            inService: item['kondisi'] == 'servis',
          ),
      ];

  final String id;
  final String name;

  /// Mis. `Deluxe Room`.
  final String type;
  final String size;
  final int capacity;
  final int pricePerHour;
  final List<Gear> gear;
}

/// Studio dari kartu, halaman detail, atau yang tercatat di pesanan.
class Studio {
  const Studio({
    required this.id,
    required this.name,
    this.area = '',
    this.city = '',
    this.address = '',
    this.photos = const [],
    this.room = '',
    this.distanceKm,
    this.pricePerHour = 0,
    this.rating,
    this.ratingCounts = const [],
    this.reviewCount = 0,
    this.minCapacity = 0,
    this.capacity = 0,
    this.slots = const [],
    this.manager,
    this.closedReason,
    this.isClosed = false,
    this.categories = const {},
    this.facilities = const {},
    this.lat,
    this.lng,
    this.about = '',
    this.rules = const [],
    this.openHours = const {},
    this.rooms = const [],
    this.freeRooms = 0,
  });

  /// Kartu di daftar studio.
  factory Studio.card(Map<String, dynamic> json) => Studio(
    id: json['id'],
    name: json['nama'],
    area: json['area'],
    city: json['kota'],
    photos: [?json['foto']],
    room: '${json['tipe']} Room',
    distanceKm: (json['jarakKm'] as num?)?.toDouble(),
    pricePerHour: json['hargaMulai'],
    rating: (json['rating']['rata'] as num?)?.toDouble(),
    reviewCount: json['rating']['jumlah'],
    minCapacity: json['kapasitasMin'],
    capacity: json['kapasitas'],
    slots: [for (final hour in json['jamKosong']) hourLabel(hour)],
    isClosed: !json['aktif'],
    closedReason: json['alasanNonaktif'],
    categories: {...json['kategori']},
    facilities: {...json['fasilitas']},
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
  );

  /// Isi lengkap untuk Detail Studio. Jaraknya cuma ada di [card].
  factory Studio.detail(Map<String, dynamic> json, {Studio? card}) {
    final rooms = [for (final room in json['rooms']) Room.fromJson(room)];
    final cheapest = rooms.isEmpty
        ? null
        : rooms.reduce((a, b) => b.pricePerHour < a.pricePerHour ? b : a);
    final sizes = [for (final room in rooms) room.capacity]..sort();
    final counts = json['rating']['perBintang'] as Map;
    return Studio(
      id: json['id'],
      name: json['nama'],
      area: json['area'],
      city: json['kota'],
      address: json['alamat'],
      photos: [...json['foto']],
      room: cheapest?.type ?? '',
      distanceKm: card?.distanceKm,
      pricePerHour: cheapest?.pricePerHour ?? 0,
      rating: (json['rating']['rata'] as num?)?.toDouble(),
      reviewCount: json['rating']['jumlah'],
      ratingCounts: [for (var star = 5; star > 0; star--) counts['$star'] ?? 0],
      minCapacity: sizes.firstOrNull ?? 0,
      capacity: sizes.lastOrNull ?? 0,
      slots: card?.slots ?? const [],
      manager: json['pengelola'],
      isClosed: !json['aktif'],
      closedReason: json['alasanNonaktif'],
      categories: {...json['kategori']},
      facilities: {...json['fasilitas']},
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      about: json['tentang'],
      rules: [...json['aturanStudio']],
      openHours: {
        for (final MapEntry(:key, :value) in (json['jamBuka'] as Map).entries)
          key: (value[0], value[1]),
      },
      rooms: rooms,
      freeRooms: json['roomKosong'],
    );
  }

  final String id;
  final String name;

  /// Jenis ruangan termurah, mis. `Deluxe Room`.
  final String room;
  final String area;
  final String city;
  final String address;

  /// `null` selama lokasi pengguna belum diizinkan.
  final double? distanceKm;
  final int pricePerHour;

  /// `null` kalau belum ada ulasan.
  final double? rating;
  final int reviewCount;

  /// Jumlah ulasan dari bintang 5 ke 1.
  final List<int> ratingCounts;
  final List<String> photos;
  final int minCapacity;
  final int capacity;
  final Set<String> categories;
  final Set<String> facilities;
  final String? manager;
  final bool isClosed;
  final String? closedReason;
  final double? lat;
  final double? lng;
  final String about;
  final List<String> rules;

  /// Jam buka dan tutup untuk `seninKamis`, `jumat`, dan `akhirPekan`.
  final Map<String, (int, int)> openHours;
  final List<Room> rooms;
  final int freeRooms;

  /// Jam mulai yang masih kosong hari ini, mis. `19:00`.
  final List<String> slots;

  String? get photo => photos.firstOrNull;
  String get location => '$area, $city';
  String? get distanceLabel => distanceKm == null ? null : '$distanceKm km';
  String get ratingLabel => rating == null ? 'Baru' : '$rating';
  String get priceLabel => rupiah(pricePerHour);
  String get capacityLabel =>
      '${minCapacity == capacity ? '' : '$minCapacity–'}$capacity orang';

  /// `120000` -> `Rp120 rb`, untuk pin peta.
  String get shortPriceLabel => 'Rp${pricePerHour ~/ 1000} rb';

  /// Data studio yang sama bisa dimuat berkali-kali.
  @override
  bool operator ==(Object other) => other is Studio && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// `9` -> `09:00`
String hourLabel(int hour) => '${'$hour'.padLeft(2, '0')}:00';

/// `120000` -> `Rp120.000`
String rupiah(int amount) {
  final digits = amount.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => '.',
  );
  return 'Rp$digits';
}
