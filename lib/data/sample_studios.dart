import '../models/studio.dart';

/// Data contoh dari design. Ganti dengan Firestore kalau koleksinya sudah ada.
abstract final class SampleStudios {
  static const _photos = 'assets/images/home';

  static const gema = Studio(
    name: 'Gema Studio',
    room: 'Regular Room',
    area: 'Kemanggisan',
    distanceKm: 1.8,
    pricePerHour: 120000,
    rating: 4.9,
    reviewCount: 42,
    minCapacity: 4,
    capacity: 6,
    photo: '$_photos/gema_studio.jpg',
    slots: ['15:00', '19:00', '20:00'],
  );
  static const irama = Studio(
    name: 'Irama Space',
    branchName: 'Irama Space Kemanggisan',
    room: 'Regular Room',
    area: 'Kemanggisan',
    distanceKm: 2.1,
    pricePerHour: 130000,
    rating: 4.7,
    reviewCount: 36,
    capacity: 4,
    photo: '$_photos/irama_space.jpg',
    slots: ['15:00', '18:00', '20:00'],
    categories: {'Rehearsal', 'Mixing'},
    address: 'Jl. Anggrek Cakra No. 7, Palmerah, Jakarta Barat',
  );
  static const ruangNada = Studio(
    name: 'Ruang Nada Studio',
    room: 'Regular Room',
    area: 'Tanjung Duren',
    distanceKm: 1.2,
    pricePerHour: 110000,
    rating: 4.8,
    reviewCount: 58,
    minCapacity: 4,
    capacity: 6,
    photo: '$_photos/ruang_nada.jpg',
    slots: ['13:00', '18:00', '20:00'],
  );
  static const melodi = Studio(
    name: 'Melodi Hub',
    room: 'Regular Room',
    area: 'Tanjung Duren',
    distanceKm: 1.5,
    pricePerHour: 100000,
    rating: 4.6,
    reviewCount: 31,
    capacity: 4,
    photo: '$_photos/melodi_hub.jpg',
    slots: ['14:00', '15:00', '19:00'],
    categories: {'Rehearsal', 'Podcast'},
  );
  static const akustika = Studio(
    name: 'Akustika Space',
    branchName: 'Akustika Space Kemanggisan',
    room: 'Deluxe Room',
    area: 'Kemanggisan',
    distanceKm: 2.4,
    pricePerHour: 150000,
    rating: 4.9,
    reviewCount: 128,
    capacity: 6,
    photo: '$_photos/akustika_space.png',
    highlight: 'Drum Set',
    slots: ['12:00', '13:00', '14:00'],
    categories: {'Rehearsal', 'Recording'},
    facilities: {'AC', 'Wi-Fi', 'Parkir', 'Operator'},
    manager: 'Akustika Music Group',
  );
  static const bintaro = Studio(
    name: 'Senada Studio',
    branchName: 'Senada Studio Bintaro',
    room: 'Regular Room',
    area: 'Bintaro',
    city: 'Tangerang Selatan',
    distanceKm: 4.8,
    pricePerHour: 120000,
    rating: 4.8,
    reviewCount: 94,
    capacity: 4,
    photo: '$_photos/irama_space.jpg',
    highlight: 'Parkir Luas',
    slots: ['18:00', '19:00', '20:00'],
    address: 'Jl. Bintaro Utama No. 8, Bintaro, Tangerang Selatan',
  );
  static const kemang = Studio(
    name: 'Senada Studio',
    branchName: 'Senada Studio Kemang',
    room: 'VIP Room',
    area: 'Kemang',
    city: 'Jakarta Selatan',
    distanceKm: 6.5,
    pricePerHour: 225000,
    rating: 4.9,
    reviewCount: 67,
    capacity: 8,
    highlight: 'Ruang Rekam',
    photo: '$_photos/ruang_nada.jpg',
    categories: {'Rehearsal', 'Recording', 'Mixing'},
    address: 'Jl. Kemang Raya No. 12, Kemang, Jakarta Selatan',
  );

  /// Sedang tutup, jadi tidak ikut di hasil pencarian.
  static const nadaKita = Studio(
    name: 'Nada Kita',
    room: 'Regular Room',
    area: 'Palmerah',
    distanceKm: 3.1,
    pricePerHour: 115000,
    rating: 4.7,
    reviewCount: 22,
    capacity: 4,
    photo: '$_photos/gema_studio.jpg',
    closedUntil: '15 Jan 2027',
    closedReason: 'Renovasi gedung',
  );

  static const all = [
    gema,
    irama,
    ruangNada,
    melodi,
    akustika,
    bintaro,
    kemang,
  ];

  /// Sumber data halaman pencarian, tinggal ditukar dengan panggilan jaringan.
  static Future<List<Studio>> fetch() async => all;
}
