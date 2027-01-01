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
    photo: '$_photos/gema_studio.jpg',
    slots: ['15:00', '19:00', '20:00'],
  );
  static const irama = Studio(
    name: 'Irama Space',
    room: 'Regular Room',
    area: 'Kemanggisan',
    distanceKm: 2.1,
    pricePerHour: 130000,
    rating: 4.7,
    photo: '$_photos/irama_space.jpg',
    slots: ['15:00', '18:00', '20:00'],
  );
  static const ruangNada = Studio(
    name: 'Ruang Nada Studio',
    room: 'Regular Room',
    area: 'Tanjung Duren',
    distanceKm: 1.2,
    pricePerHour: 110000,
    rating: 4.8,
    photo: '$_photos/ruang_nada.jpg',
  );
  static const melodi = Studio(
    name: 'Melodi Hub',
    room: 'Regular Room',
    area: 'Tanjung Duren',
    distanceKm: 1.5,
    pricePerHour: 100000,
    rating: 4.6,
    photo: '$_photos/melodi_hub.jpg',
  );
  static const akustika = Studio(
    name: 'Akustika Space',
    room: 'Deluxe Room',
    area: 'Kemanggisan',
    distanceKm: 2.4,
    pricePerHour: 150000,
    rating: 4.9,
    reviewCount: 128,
    capacity: 6,
    photo: '$_photos/akustika_space.png',
  );

  static const availableToday = [gema, irama];
  static const nearest = [ruangNada, melodi];
  static const topRated = akustika;
}
