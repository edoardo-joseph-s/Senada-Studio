import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:senada_studio/data/api.dart';
import 'package:senada_studio/data/login.dart';
import 'package:senada_studio/models/dates.dart';
import 'package:senada_studio/state/app_state.dart';

typedef Json = Map<String, dynamic>;

class FakeLogin implements Login {
  FakeLogin([this.email = 'raka@example.test']);

  final _changes = StreamController<void>.broadcast(sync: true);

  @override
  String? email;
  bool _verified = true;
  bool? remembered;

  @override
  bool get verified => email != null && _verified;
  final sentTo = <String>[];

  @override
  Stream<void> get changes => Stream.multi((listener) {
    listener.add(null);
    final sub = _changes.stream.listen(listener.add);
    listener.onCancel = sub.cancel;
  });

  @override
  Future<String?> token() async => email;
  @override
  Future<void> reload() async => _verified = true;
  @override
  Future<void> signIn(
    String email,
    String password, {
    bool remember = true,
  }) async {
    remembered = remember;
    if (password == 'salah') {
      throw const ApiError('Email atau kata sandi salah.');
    }
    this.email = email;
    _changes.add(null);
  }

  @override
  bool hasPassword = true;
  @override
  bool hasGoogle = false;
  @override
  Future<void> setGoogle(bool on) async => hasGoogle = on;
  @override
  Future<void> signInWithGoogle() async {
    hasGoogle = true;
    hasPassword = false;
    email = 'raka@example.test';
    _changes.add(null);
  }

  int googleConfirms = 0;
  @override
  Future<void> confirmGoogle() async => googleConfirms++;

  @override
  Future<void> register(String name, String email, String password) async {
    this.email = email;
    _verified = false;
    _changes.add(null);
  }

  @override
  Future<void> sendVerification() async => sentTo.add(email!);
  @override
  Future<void> sendPasswordReset(String email) async => sentTo.add(email);
  @override
  Future<void> confirmPassword(String password) async {
    if (password == 'salah') {
      throw const ApiError('Email atau kata sandi salah.');
    }
  }

  @override
  Future<void> signOut() async {
    email = null;
    _changes.add(null);
  }
}

int ms(int year, int month, int day, [int hour = 0, int minute = 0]) =>
    DateTime.utc(year, month, day, hour - 7, minute).millisecondsSinceEpoch;

/// Backend di memori dengan bentuk data yang sama. Aturannya disederhanakan,
/// yang asli dites di `backend/test`.
class FakeServer {
  DateTime now = DateTime(2026, 12, 27, 9, 41);
  bool offline = false;
  final login = FakeLogin();

  /// Semua permintaan yang mengubah data, mis. `POST /bookings`.
  final changes = <(String, Object?)>[];

  late final app = AppState(
    Api(
      token: login.token,
      client: MockClient.streaming((request, body) async {
        // Tidak pernah tersambung, jadi tidak ada timer yang tertinggal.
        if (request.url.path == '/api/langsung') {
          return Completer<http.StreamedResponse>().future;
        }
        if (offline) throw http.ClientException('offline');
        final bytes = await body.toBytes();
        final type = request.headers['Content-Type'] ?? '';
        final (status, json) = _answer(
          request.method,
          request.url.path.substring(4),
          request.url.queryParameters,
          type.startsWith('application/json')
              ? jsonDecode(utf8.decode(bytes))
              : null,
        );
        return http.StreamedResponse(
          Stream.value(utf8.encode(jsonEncode(json))),
          status,
        );
      }),
    ),
    login,
    now: () => now,
  );

  final Json profile = {
    'nama': 'Raka Pratama',
    'email': 'raka@example.test',
    'noHp': '0812-3456-7890',
    'foto': null,
    'favorit': ['melodi', 'gema', 'ruang-nada', 'akustika'],
    'dilihat': [
      {'studioId': 'akustika', 'pada': ms(2026, 12, 27, 8)},
      {'studioId': 'melodi', 'pada': ms(2026, 12, 26, 8)},
    ],
    'notif': <String, dynamic>{},
    'setujuVersi': '1',
  };

  String? blocked;
  String termsVersion = '1';

  final aturan = {
    'biayaLayanan': 5000,
    'biayaAplikasi': 2000,
    'ppn': 11,
    'batasBayarMenit': 5,
    'durasiJam': 2,
    'batasUbahHari': 1,
    'batasTelatMenit': 15,
    'maksHari': 7,
    'refundHariSama': false,
  };

  final List<Json> studios = [
    _studio(
      'akustika',
      'Akustika Space',
      'Kemanggisan',
      1.9,
      [
        _room(1, 'Deluxe', 150000, 6, [
          _gear('Drum Set', 'Yamaha Stage Custom', 1, 'Instrumen'),
          _gear('Gitar Listrik', 'Fender Stratocaster', 2, 'Instrumen'),
          _gear('Ampli Gitar', 'Marshall', 1, 'Audio & Amplifier', 'servis'),
        ]),
        _room(2, 'VIP', 225000, 6),
      ],
      rating: 4.9,
      count: 128,
      facilities: ['AC', 'Wi-Fi', 'Operator'],
    ),
    _studio(
      'gema',
      'Gema Studio',
      'Kemanggisan',
      1.2,
      [_room(1, 'Regular', 120000, 6)],
      rating: 4.7,
      count: 86,
    ),
    _studio('irama', 'Irama Space', 'Kemanggisan', 1.5, [
      _room(1, 'Regular', 130000, 4),
    ]),
    _studio(
      'ruang-nada',
      'Ruang Nada Studio',
      'Tanjung Duren',
      0.8,
      [_room(1, 'Regular', 110000, 6)],
      rating: 4.8,
      count: 64,
    ),
    _studio(
      'melodi',
      'Melodi Hub',
      'Tanjung Duren',
      1.1,
      [_room(1, 'Regular', 100000, 4)],
      rating: 4.6,
      count: 41,
    ),
    _studio('kemang', 'Senada Studio Kemang', 'Kemang', 2.6, [
      _room(3, 'VIP', 225000, 8),
    ], city: 'Jakarta Selatan'),
    _studio('nada-kita', 'Nada Kita', 'Palmerah', 2.2, [
      _room(1, 'Regular', 115000, 6),
    ], closed: 'Renovasi gedung'),
  ];

  /// Jam penuh per `studio/room/tanggal`.
  final Map<String, Set<int>> full = {
    'akustika/room-1/2026-12-27': {10, 11, 17},
  };

  late final List<Json> bookings = [
    booking('SND-3012-112', 'kemang', ms(2026, 12, 30, 19)),
    booking(
      'SND-2812-044',
      'irama',
      ms(2026, 12, 28, 14),
      status: 'dibatalkan',
      refund: {
        'jumlah': 295600,
        'alasan': 'Alat rusak',
        'status': 'menunggu_rekening',
      },
    ),
    booking(
      'SND-2012-041',
      'akustika',
      ms(2026, 12, 20, 14),
      status: 'selesai',
    ),
    booking(
      'SND-0612-022',
      'gema',
      ms(2026, 12, 6, 14),
      status: 'tidak_datang',
    ),
    booking(
      'SND-2811-063',
      'akustika',
      ms(2026, 11, 28, 14),
      status: 'kedaluwarsa',
    )..['dibayarPada'] = null,
  ];

  late final List<Json> reviews = [
    _review('SND-1012-001', 'Raka Pratama', 5, 'Kedap suara banget.'),
    _review('SND-0912-001', 'Salsa Amalia', 3, 'AC-nya kurang dingin.')
      ..['balasan'] = {'teks': 'Makasih, sudah kami servis.', 'pada': 1},
  ];
  late final List<Json> myReviews = [
    _review('SND-1012-001', 'Raka Pratama', 5, 'Kedap suara banget.'),
    _review('SND-0112-001', 'Raka Pratama', 1, 'Spam')
      ..['disembunyikan'] = 'Promosi atau spam',
  ];
  late final List<Json> notices = [
    {
      'judul': 'Booking kamu 3 hari lagi',
      'isi': 'Senada Studio Kemang, Rabu 30 Des jam 19:00.',
      'kode': 'SND-3012-112',
      'dibaca': false,
      'pada': ms(2026, 12, 27, 8),
    },
    {
      'judul': 'Booking dibatalkan studio',
      'isi': 'Isi rekening biar Rp295.600 kembali.',
      'kode': 'SND-2812-044',
      'dibaca': true,
      'pada': ms(2026, 12, 26, 8),
    },
  ];
  final List<Json> chats = [];

  Json booking(
    String code,
    String studioId,
    int start, {
    String status = 'aktif',
    Json? refund,
    String? roomId,
  }) {
    final studio = studios.firstWhere((s) => s['id'] == studioId);
    final room = (studio['rooms'] as List).firstWhere(
      (r) => roomId == null || r['id'] == roomId,
    );
    final rent = (room['harga'] as int) * 2;
    final tax = (rent * 0.11).round();
    final at = wib(start);
    return {
      'kode': code,
      'studioId': studioId,
      'studioNama': studio['nama'],
      'studioFoto': null,
      'area': studio['area'],
      'kota': studio['kota'],
      'alamat': studio['alamat'],
      'roomId': room['id'],
      'roomNama': room['nama'],
      'tipe': room['tipe'],
      'mulai': start,
      'selesai': start + 2 * 3600 * 1000,
      'catatan': '',
      'aturan': aturan,
      'rincian': {
        'sewaPerJam': room['harga'],
        'sewa': rent,
        'biayaLayanan': 5000,
        'biayaAplikasi': 2000,
        'ppn': tax,
        'total': rent + tax + 7000,
      },
      'status': status,
      'batasBayar': start,
      'dibayarPada': ms(2026, 12, 20, 9),
      'refund': refund,
      'batasUbah': dateKey(at.addDays(-1)),
      'bisaUbah': status == 'aktif' && at.dateOnly.isAfter(now.dateOnly),
      'bisaBatal':
          status == 'belum_bayar' ||
          status == 'aktif' && at.dateOnly.isAfter(now.dateOnly),
      'qrCheckin': status == 'aktif' ? '$code:tiket' : null,
    };
  }

  /// Pesanan hari ini yang belum dibayar.
  Json unpaid([int hour = 14]) {
    final order = booking(
      'SND-2712-084',
      'akustika',
      ms(2026, 12, 27, hour),
      status: 'belum_bayar',
    );
    order['dibayarPada'] = null;
    order['batasBayar'] =
        ms(2026, 12, 27, now.hour, now.minute + 5) + now.second * 1000;
    bookings.add(order);
    return order;
  }

  /// Status berubah di server, mis. karena QR dibayar.
  void setStatus(Json order, String status) {
    order['status'] = status;
    order['dibayarPada'] = status == 'aktif' ? ms(2026, 12, 27, 9, 42) : null;
    order['qrCheckin'] = status == 'aktif' ? '${order['kode']}:tiket' : null;
    app.touch({'bookings', 'slots'});
  }

  Json _schedule(Json studio, String date) => {
    'buka': 10,
    'tutup': 22,
    'durasiJam': 2,
    'rooms': [
      for (final room in studio['rooms'])
        () {
          final taken = {
            ...?full['${studio['id']}/${room['id']}/$date'],
            for (final b in bookings)
              if (b['studioId'] == studio['id'] &&
                  b['roomId'] == room['id'] &&
                  const {'aktif', 'belum_bayar'}.contains(b['status']) &&
                  dateKey(wib(b['mulai'])) == date) ...[
                wib(b['mulai']).hour,
                wib(b['mulai']).hour + 1,
              ],
          };
          return {
            ...room as Json,
            'penuh': [...taken],
            'jamMulai': [
              for (var h = 10; h < 21; h++)
                if (!taken.contains(h) && !taken.contains(h + 1)) h,
            ],
          };
        }(),
    ],
  };

  Json _card(Json studio) {
    final rooms = studio['rooms'] as List;
    final sizes = [for (final r in rooms) r['kapasitas'] as int]..sort();
    return {
      ...studio,
      'foto': (studio['foto'] as List).firstOrNull,
      'tipe': rooms.first['tipe'],
      'hargaMulai': rooms.first['harga'],
      'kapasitasMin': sizes.first,
      'kapasitas': sizes.last,
      'jamKosong': studio['aktif'] ? [19, 20] : const <int>[],
    };
  }

  (int, Object?) _answer(
    String method,
    String path,
    Map<String, String> query,
    dynamic body,
  ) {
    if (method != 'GET') changes.add(('$method $path', body));
    (int, Object?) fail(int status, String text, [Json data = const {}]) =>
        (status, {'error': text, ...data});
    const ok = (200, {'ok': true});
    final parts = path.split('/').sublist(1);
    final blocked = this.blocked;
    if (blocked != null &&
        !const {'konten', 'studios', 'bantuan'}.contains(parts.first)) {
      return fail(403, 'Akunmu lagi diblokir.', {
        'diblokir': true,
        'alasan': blocked,
      });
    }
    switch (('$method ${parts.first}', parts.length)) {
      case ('GET studios', 1):
        final ids = query['id']?.split(',');
        return (
          200,
          [
            for (final s in studios)
              if (ids?.contains(s['id']) ?? s['aktif']) _card(s),
          ],
        );
      case ('GET studios', _):
        final studio = studios.firstWhere((s) => s['id'] == parts[1]);
        return (
          200,
          switch (parts.elementAtOrNull(2)) {
            'jadwal' => _schedule(studio, query['tanggal']!),
            'ulasan' => studio['id'] == 'akustika' ? reviews : const [],
            _ => studio,
          },
        );
      case ('GET konten', _):
        return (200, _content(parts[1]));
      case ('POST akun', _) when parts[1] == 'masuk':
        return (200, profile);
      case ('GET akun', 1):
        return (200, profile);
      case ('PATCH akun', 1):
        final Json values = body;
        (profile['notif'] as Map).addAll(
          values.remove('notif') ?? const <String, dynamic>{},
        );
        profile.addAll(values);
        return (200, profile);
      case ('PUT akun', _) when parts[1] == 'favorit':
        (profile['favorit'] as List).add(parts[2]);
        return ok;
      case ('DELETE akun', 3):
        (profile['favorit'] as List).remove(parts[2]);
        return ok;
      case ('PUT akun', _):
        (profile['dilihat'] as List)
          ..removeWhere((v) => v['studioId'] == parts[2])
          ..insert(0, {'studioId': parts[2], 'pada': ms(2026, 12, 27, 9)});
        return ok;
      case ('GET akun', _):
        return (200, notices);
      case ('POST akun', _):
        for (final notice in notices) {
          notice['dibaca'] = true;
        }
        return ok;
      case ('GET bookings', 1):
        return (200, bookings);
      case ('POST bookings', 1):
        final start =
            DateTime.parse('${body['tanggal']}T00:00:00Z')
                        .millisecondsSinceEpoch +
                    (body['jam'] - 7) * 3600 * 1000
                as int;
        final studio = studios.firstWhere((s) => s['id'] == body['studioId']);
        final room = (_schedule(studio, body['tanggal'])['rooms'] as List)
            .firstWhere((r) => r['id'] == body['roomId']);
        if (!(room['jamMulai'] as List).contains(body['jam'])) {
          return fail(409, 'Slot ini baru saja terisi.', {'slotTerisi': true});
        }
        final order = booking(
          'SND-2712-084',
          body['studioId'],
          start,
          status: 'belum_bayar',
          roomId: body['roomId'],
        );
        order['dibayarPada'] = null;
        order['batasBayar'] = ms(2026, 12, 27, now.hour, now.minute + 5);
        bookings.add(order);
        return (201, order);
      case ('GET bookings', _):
        final order = bookings.firstWhere((b) => b['kode'] == parts[1]);
        return (
          200,
          {
            ...order,
            'kontak': {'whatsapp': '081234567890', 'telepon': ''},
          },
        );
      case ('POST bookings', _):
        final order = bookings.firstWhere((b) => b['kode'] == parts[1]);
        final held = {
          'status': 'menunggu',
          'rekening': body is Map ? body['rekening'] ?? body : null,
        };
        switch (parts[2]) {
          case 'qris':
            return (
              200,
              {'tautan': 'https://pay.example.test/${order['kode']}'},
            );
          case 'jadwal':
            order['mulai'] = ms(
              2026,
              12,
              DateTime.parse(body['tanggal']).day,
              body['jam'],
            );
          case 'batal':
            order.addAll({
              'status': 'dibatalkan',
              if (order['dibayarPada'] != null)
                'refund': {
                  'jumlah': order['rincian']['total'] - 7000,
                  'alasan': body['alasan'],
                  ...held,
                },
            });
          case 'rekening':
            (order['refund'] as Map).addAll(held);
          case 'ulasan':
            order['diulas'] = true;
            return (201, {'ok': true});
          case 'lapor-datang':
            order['laporanDatang'] = 1;
        }
        return (200, order);
      case ('GET ulasan', _):
        return (200, myReviews);
      case ('GET bantuan', _):
        return (200, chats);
      case ('POST bantuan', final length):
        final message = {'dari': 'penyewa', 'teks': body['pesan'], 'pada': 1};
        if (length > 1) {
          (chats.first['pesan'] as List).add(message);
          return ok;
        }
        chats.add({
          'id': 'bantuan-1',
          'topik': body['topik'],
          'status': 'belum_dibalas',
          'pesan': [message],
        });
        return (201, chats.last);
      default:
        return ok;
    }
  }

  Json _content(String id) => switch (id) {
    'aturan' => aturan,
    'pilihan' => {
      'isi': {
        'kategori': ['Rehearsal', 'Recording', 'Podcast', 'Mixing'],
        'fasilitas': ['AC', 'Wi-Fi', 'Parkir', 'Operator'],
        'area': ['Jakarta Barat', 'Jakarta Selatan', 'Depok'],
      },
    },
    'banner' => {
      'isi': [
        {
          'judul': 'Masih ada slot malam ini',
          'keterangan': 'Gema Studio kosong jam 19:00 dan 20:00',
          'tombol': 'Lihat Slot',
          'tujuan': 'studio/gema',
          'gambar': null,
        },
      ],
    },
    'faq' => {
      'isi': [
        {'tanya': 'Gimana cara booking studio?', 'jawab': 'Pilih, lalu bayar.'},
        {'tanya': 'Boleh datang telat?', 'jawab': 'Maksimal 15 menit.'},
      ],
    },
    _ => {
      'versi': termsVersion,
      'isi': [
        {'judul': 'Booking dan pembayaran', 'teks': 'Pembayaran pakai QRIS.'},
      ],
    },
  };
}

Json _gear(
  String name,
  String brand,
  int count,
  String category, [
  String condition = 'baik',
]) => {
  'nama': name,
  'merek': brand,
  'jumlah': count,
  'kategori': category,
  'kondisi': condition,
};

Json _room(
  int number,
  String type,
  int price,
  int capacity, [
  List<Json> gear = const [],
]) => {
  'id': 'room-$number',
  'nama': 'Room $number',
  'tipe': type,
  'harga': price,
  'kapasitas': capacity,
  'ukuran': '5 × 4 m',
  'alat': gear,
};

Json _studio(
  String id,
  String name,
  String area,
  double distance,
  List<Json> rooms, {
  double? rating,
  int count = 0,
  String city = 'Jakarta Barat',
  List<String> facilities = const ['AC', 'Wi-Fi'],
  String? closed,
}) => {
  'id': id,
  'nama': name,
  'pengelola': 'Kelola sendiri',
  'area': area,
  'kota': city,
  'alamat': 'Jl. $area Raya No. 45, $city',
  'lat': -6.2 + distance / 30,
  'lng': 106.78 + distance / 300,
  'foto': id == 'akustika' ? ['/api/foto/1', '/api/foto/2'] : const <String>[],
  'jarakKm': distance,
  'rating': {
    'rata': rating,
    'jumlah': count,
    'perBintang': {'5': count},
  },
  'kategori': ['Rehearsal'],
  'fasilitas': facilities,
  'aktif': closed == null,
  'alasanNonaktif': closed,
  'tentang': 'Ruangan ber-AC, tinggal colok dan main.',
  'aturanStudio': ['Jangan merokok di dalam ruangan'],
  'jamBuka': {
    'seninKamis': [10, 22],
    'jumat': [10, 22],
    'akhirPekan': [10, 22],
  },
  'rooms': rooms,
  'roomKosong': rooms.length,
};

Json _review(String code, String name, int stars, String text) => {
  'kode': code,
  'nama': name,
  'studioNama': 'Akustika Space',
  'studioFoto': null,
  'roomNama': 'Room 1',
  'tipe': 'Deluxe',
  'tanggal': '2026-12-10',
  'bintang': stars,
  'teks': text,
  'foto': const <String>[],
  'dibuat': ms(2026, 12, 25, 9),
  'balasan': null,
  'disembunyikan': null,
};
