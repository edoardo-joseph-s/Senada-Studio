/// Satu ruangan studio seperti yang tampil di kartu dan daftar.
class Studio {
  const Studio({
    required this.name,
    required this.room,
    required this.area,
    required this.distanceKm,
    required this.pricePerHour,
    required this.rating,
    required this.photo,
    this.city = 'Jakarta Barat',
    this.branchName,
    this.reviewCount = 0,
    this.minCapacity,
    this.capacity = 0,
    this.highlight,
    this.slots = const [],
    this.address = 'Jl. Kemanggisan Raya No. 45, Palmerah, Jakarta Barat',
    this.manager,
    this.closedUntil,
    this.closedReason,
    this.categories = const {'Rehearsal'},
    this.facilities = const {'AC', 'Wi-Fi', 'Parkir'},
  });

  final String name;
  final String room;
  final String area;
  final String city;

  /// Nama lengkap kalau studionya punya cabang, mis. `Akustika Space Kemanggisan`.
  final String? branchName;
  final double distanceKm;
  final int pricePerHour;
  final double rating;
  final String photo;
  final int reviewCount;
  final int? minCapacity;
  final int capacity;

  /// Kelebihan yang tampil di kartu Favorit, mis. `Drum Set`.
  final String? highlight;
  final Set<String> categories;
  final Set<String> facilities;

  final String address;
  final String? manager;

  /// Terisi kalau studionya sedang tutup, mis. `15 Jan 2027`.
  final String? closedUntil;
  final String? closedReason;

  /// Jam kosong hari ini, mis. `19:00`.
  final List<String> slots;

  String get title => '${branchName ?? name} – $room';

  /// Ruangan lain di studio yang sama.
  Studio withRoom(String room, int pricePerHour) => Studio(
    name: name,
    branchName: branchName,
    room: room,
    area: area,
    city: city,
    distanceKm: distanceKm,
    pricePerHour: pricePerHour,
    rating: rating,
    reviewCount: reviewCount,
    minCapacity: minCapacity,
    capacity: capacity,
    photo: photo,
    highlight: highlight,
    slots: slots,
    categories: categories,
    facilities: facilities,
    address: address,
    manager: manager,
  );

  bool get isClosed => closedUntil != null;
  String get location => '$area, $city';
  String get distanceLabel => '$distanceKm km';
  String get priceLabel => rupiah(pricePerHour);
  String get capacityLabel =>
      '${minCapacity == null ? '' : '$minCapacity–'}$capacity orang';

  /// `120000` -> `Rp120 rb`, untuk pin peta.
  String get shortPriceLabel => 'Rp${pricePerHour ~/ 1000} rb';
}

/// `120000` -> `Rp120.000`
String rupiah(int amount) {
  final digits = amount.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => '.',
  );
  return 'Rp$digits';
}
