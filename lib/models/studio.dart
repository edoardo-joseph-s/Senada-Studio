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
    this.reviewCount = 0,
    this.capacity = 0,
    this.slots = const [],
  });

  final String name;
  final String room;
  final String area;
  final double distanceKm;
  final int pricePerHour;
  final double rating;
  final String photo;
  final int reviewCount;
  final int capacity;

  /// Jam kosong hari ini, mis. `19:00`.
  final List<String> slots;

  String get distanceLabel => '$distanceKm km';

  /// `120000` -> `Rp120.000`
  String get priceLabel {
    final digits = pricePerHour.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+$)'),
      (_) => '.',
    );
    return 'Rp$digits';
  }

  /// `120000` -> `Rp120 rb`, untuk pin peta.
  String get shortPriceLabel => 'Rp${pricePerHour ~/ 1000} rb';
}
