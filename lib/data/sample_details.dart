import '../models/review.dart';

/// Isi Detail Studio dari design. Di design cuma ada punya Akustika Space,
/// jadi sementara dipakai untuk semua studio.
abstract final class SampleDetails {
  static const size = '5 × 4 m';
  static const openHours = '10:00–22:00';
  static const freeRooms = '2 dari 3';
  static const about =
      'Ruangan 5 × 4 m ber-AC. Sudah ada drum set, 2 speaker, mic vokal, dan '
      'gitar listrik, jadi tinggal colok dan main. Cocok buat latihan band, '
      'rekaman vokal, atau live session. Ada operator yang bantu setup alat.';
  static const highlights = [
    ('drum', 'Drum set'),
    ('speaker', '2 speaker'),
    ('mic', 'Mic vokal'),
    ('guitar', 'Gitar listrik'),
  ];
  static const rules = [
    'Jangan merokok di dalam ruangan',
    'Telat maksimal 15 menit',
    'Ubah jadwal atau batal maksimal H-1',
  ];

  static const equipment = {
    'Instrumen': [
      ('drum', 'Drum Set', 'Yamaha Stage Custom + Zildjian', '1 unit'),
      ('guitar', 'Gitar Listrik', 'Fender Stratocaster Standard', '2 unit'),
      ('bass', 'Bass Listrik', 'Ibanez 4-String', '1 unit'),
      ('keyboard', 'Keyboard', 'Roland Juno-DS 61 Keys', '1 unit'),
    ],
    'Audio & Amplifier': [
      ('speaker', 'Speaker Aktif', 'Yamaha DBR12 (12 inch)', '2 unit'),
      (
        'amp',
        'Ampli Gitar & Bass',
        'Marshall DSL40 & Ampeg BA-115',
        '3 unit, 1 diservis',
      ),
      ('mixer', 'Audio Mixer', 'Soundcraft Ui16 (16 channel)', '1 unit'),
    ],
    'Vokal & Aksesoris': [
      ('mic', 'Mic Vokal', 'Shure SM58 + Stand Mic', '3 unit'),
      ('headphone', 'Headphone Monitor', 'Audio-Technica ATH-M40x', '4 unit'),
      ('cable', 'Kabel & Stand', 'Kabel Canare, Stand Hercules', 'Tersedia'),
    ],
  };

  static const reviews = [
    Review(
      author: 'Raka Pratama',
      when: '2 hari lalu',
      stars: 5,
      room: 'Room 1',
      text:
          'Akustik ruangannya mantap, kedap suara banget. Drum dan ampli '
          'terawat dengan baik, AC juga dingin.',
      photos: [
        'assets/images/home/ruang_nada.jpg',
        'assets/images/home/akustika_space.png',
      ],
    ),
    Review(
      author: 'Nadia Putri',
      when: '1 minggu lalu',
      stars: 5,
      room: 'Room 2',
      text:
          'Operator ramah dan sangat membantu waktu setup mic. Ruangannya '
          'bersih dan nyaman buat latihan band.',
      reply: 'Makasih banyak, Nadia! Ditunggu latihan berikutnya, ya.',
    ),
    Review(
      author: 'Dimas Aditya',
      when: '2 minggu lalu',
      stars: 4,
      room: 'Room 1',
      text:
          'Lokasi strategis dan parkir aman. Ruangan oke, cuma kemarin agak '
          'menunggu sebentar saat pergantian sesi.',
    ),
    Review(
      author: 'Salsa Amalia',
      when: '3 minggu lalu',
      stars: 3,
      room: 'Room 2',
      text: 'Alatnya oke, tapi ruang tunggunya sempit kalau lagi ramai.',
      reply: 'Makasih masukannya, Salsa. Ruang tunggunya lagi kami tata ulang.',
    ),
  ];

  /// Foto studio ini dulu, lalu foto contoh lain.
  static List<String> photos(String main) => {
    main,
    for (final name in const [
      'akustika_space.png',
      'gema_studio.jpg',
      'irama_space.jpg',
      'ruang_nada.jpg',
      'melodi_hub.jpg',
      'banner_slot.jpg',
    ])
      'assets/images/home/$name',
  }.take(6).toList();
}
