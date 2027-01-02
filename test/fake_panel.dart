import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_app.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/data/api.dart';
import 'package:senada_studio/models/dates.dart';

import 'fake_server.dart';
import 'helpers.dart';

export 'fake_server.dart' show Json, ms;
export 'helpers.dart' show settle;

/// Backend panel di memori dengan bentuk data yang sama. Perubahan cuma
/// dicatat di [changes], aturannya dites di `backend/test`.
class FakePanel {
  FakePanel([this.role, this.hour = 13, this.minute = 40])
    : login = FakeLogin(role == null ? null : 'ayu@senada.example');

  /// Kosong berarti akunnya tidak punya akses ke panel.
  PanelRole? role;
  final int hour;
  final int minute;
  final FakeLogin login;
  List<String> studioIds = ['akustika', 'loft'];
  bool offline = false;

  final changes = <(String, Object?)>[];

  /// Jawaban khusus untuk satu perubahan, mis. `POST /panel/tim/pencairan`.
  final replies = <String, (int, Object?)>{};

  late final state = AdminState(
    Api(
      token: login.token,
      client: MockClient.streaming((request, body) async {
        final path = request.url.path.substring(4);
        // Tidak pernah tersambung, jadi tidak ada timer yang tertinggal.
        if (path == '/langsung') {
          return Completer<http.StreamedResponse>().future;
        }
        if (offline) throw http.ClientException('offline');
        final text = utf8.decode(await body.toBytes(), allowMalformed: true);
        var answer = (200, <String, dynamic>{'ok': true} as Object?);
        if (path == '/akun/masuk') {
          answer = (200, const {'nama': 'Ayu Lestari'});
        } else if (request.method == 'GET') {
          answer = _get(path, request.url.queryParameters);
        } else {
          final key = '${request.method} $path';
          changes.add((key, text.isEmpty ? null : jsonDecode(text)));
          answer = replies[key] ?? answer;
        }
        return http.StreamedResponse(
          Stream.value(utf8.encode(jsonEncode(answer.$2))),
          answer.$1,
        );
      }),
    ),
    login,
    now: () => DateTime(2026, 12, 27, hour, minute),
  );

  late final List<Json> studios = [
    studio('akustika', 'Akustika Space', [
      room(1, 'Deluxe', 150000, [
        _gear('Drum Set', 'Yamaha', 1),
        _gear('Gitar Listrik', 'Fender', 2, 'servis'),
      ]),
      room(2, 'VIP', 225000),
    ]),
    studio('melodi', 'Melodi Hub', [room(1, 'Regular', 100000)]),
    studio('nada-kita', 'Nada Kita', [
      room(1, 'Regular', 115000),
    ], closed: 'Renovasi gedung'),
  ];

  /// Studio yang baru disetujui dan belum punya booking.
  late final loft = studio('loft', 'Akustika Loft', [room(1, 'Deluxe', 150000)])
    ..['rating'] = <String, dynamic>{};

  late final List<Json> bookings = [
    booking('SND-2712-084', ms(2026, 12, 27, 14)),
    booking('SND-2712-091', ms(2026, 12, 27, 18)),
    booking('SND-2712-060', ms(2026, 12, 27, 12), status: 'sedang_main'),
    booking('SND-2612-038', ms(2026, 12, 26, 14), status: 'tidak_datang')
      ..['laporanDatang'] = ms(2026, 12, 26, 15),
    booking('SND-2712-088', ms(2026, 12, 27, 20), status: 'kedaluwarsa')
      ..['dibayarPada'] = null
      ..['bayarTelat'] = {
        'id': 'QR-1',
        'jumlah': 340000,
        'pada': ms(2026, 12, 27, 13, 20),
        'status': 'dicek',
      },
    booking('SND-2012-041', ms(2026, 12, 20, 14), status: 'selesai'),
    refunded('SND-2812-022', 'menunggu', due: '2027-01-05'),
    refunded('SND-2912-030', 'ditahan'),
    refunded('SND-2212-011', 'terkirim'),
  ];

  Json refunded(String code, String status, {String? due}) =>
      booking(code, ms(2026, 12, 29, 14), status: 'dibatalkan')
        ..['refund'] = {
          'jumlah': 333000,
          'alasan': 'Diminta penyewa',
          'status': status,
          'dimintaPada': ms(2026, 12, 26, 9),
          'batasKirim': due,
          'masalah': status == 'ditahan' ? 'Nama pemilik rekening beda.' : null,
          'rekening': {
            'bank': 'BCA',
            'nomor': '1234567890',
            'nama': 'Raka Pratama',
          },
          if (status == 'terkirim') ...{
            'dikirimPada': ms(2026, 12, 26, 15),
            'oleh': 'Reza Maulana',
          },
        };

  List<Json> blocks = [
    {'roomId': 'room-2', 'jam': 10, 'alasan': 'Servis AC'},
    {'roomId': 'room-2', 'jam': 11, 'alasan': 'Servis AC'},
  ];

  late final List<Json> payouts = [
    _payout('akustika', 'Akustika Space', 1200000, 'siap'),
    _payout('melodi', 'Melodi Hub', 400000, 'cek_rekening'),
  ];

  final List<Json> reviews = [
    {..._review('SND-1012-001', 1, 'Pesan di tempat lain aja')}
      ..['dilaporkan'] = true
      ..['laporan'] = [
        {'pelapor': 'studio:akustika', 'alasan': 'Promosi atau spam'},
      ],
    {..._review('SND-0912-001', 5, 'Kedap suara banget.')}
      ..['balasan'] = {'teks': 'Makasih!', 'pada': 1},
  ];

  late final List<Json> applications = [application('ditinjau')];

  /// Pendaftaran milik akun yang masuk.
  final List<Json> mine = [];

  Json application(String status) => {
    'id': 'daftar-1',
    'uid': 'tono',
    'email': 'tono@email.example',
    'pengelola': 'Tono Wibowo',
    'nama': 'Harmoni Lab',
    'tentang': 'Studio latihan',
    'alamat': 'Jl. Palmerah Barat No. 21',
    'area': 'Palmerah',
    'kota': 'Jakarta Barat',
    'whatsapp': '081200000000',
    'jamBuka': _hours,
    'kategori': ['Rehearsal'],
    'fasilitas': ['AC'],
    'rooms': [room(1, 'Regular', 110000)],
    'foto': [for (var i = 0; i < 6; i++) '/api/foto/$i'],
    'fotoKtp': '/api/foto/ktp',
    'rekening': {'bank': 'BCA', 'nomor': '0011223344', 'nama': 'Tono Wibowo'},
    'lat': null,
    'lng': null,
    'status': status,
    'perbaikan': status == 'perlu_perbaikan' ? ['Tambah foto room'] : [],
    'pesan': status == 'draft' ? '' : 'Fotonya kurang jelas.',
    'dicek': <String>[],
    'studioId': null,
    'dibuat': ms(2026, 12, 20),
    'diajukanPada': status == 'draft' ? null : ms(2026, 12, 26, 9),
    'diperiksaPada': ms(2026, 12, 27, 9),
  };

  Json booking(
    String code,
    int start, {
    String status = 'aktif',
    String studioId = 'akustika',
  }) => {
    'kode': code,
    'uid': 'raka',
    'nama': 'Raka Pratama',
    'email': 'raka@email.example',
    'noHp': '081234567890',
    'studioId': studioId,
    'studioNama': 'Akustika Space',
    'studioFoto': null,
    'area': 'Kemanggisan',
    'kota': 'Jakarta Barat',
    'roomId': 'room-1',
    'roomNama': 'Room 1',
    'tipe': 'Deluxe',
    'mulai': start,
    'selesai': start + 2 * 3600 * 1000,
    'catatan': '',
    'status': status,
    'dibuat': ms(2026, 12, 20, 9),
    'dibayarPada': ms(2026, 12, 20, 9, 3),
    'bayarTelat': null,
    'aturan': {'batasTelatMenit': 15, 'ppn': 11},
    'rincian': {
      'sewa': 300000,
      'biayaLayanan': 5000,
      'biayaAplikasi': 2000,
      'ppn': 33000,
      'total': 340000,
      'komisi': 30000,
    },
    'catatanTim': <Json>[],
    'riwayat': [
      {'judul': 'Booking dibuat', 'oleh': null, 'pada': ms(2026, 12, 20, 9)},
      {'judul': 'Check-in', 'oleh': 'Tika', 'pada': ms(2026, 12, 27, 12)},
    ],
  };

  (int, Object?) _get(String path, Map<String, String> query) {
    final role = this.role;
    final parts = path.split('/').sublist(1);
    Json? find(List<Json> items, String key, String value) =>
        items.where((item) => item[key] == value).firstOrNull;
    (int, Object?) found(Object? item) =>
        item == null ? (404, const {'error': 'Nggak ketemu.'}) : (200, item);
    bool on(Json b, String date) => dateKey(wib(b['mulai'])).startsWith(date);

    switch (parts) {
      case ['panel', 'saya']:
        return role == null
            ? (403, const {'error': 'Akun ini nggak punya akses ke panel.'})
            : (
                200,
                {
                  'nama': 'Ayu Lestari',
                  'email': login.email,
                  'peran': role.key,
                  'studioIds': role.team ? null : studioIds,
                },
              );
      case ['pendaftaran']:
        return (200, mine);
      case ['pendaftaran', 'aturan'] || ['panel', 'tim', 'aturan']:
        return (200, _rules);
      case ['konten', 'pilihan']:
        return (200, _options);
      case ['studios', _, 'jadwal']:
        return (
          200,
          {
            'buka': 10,
            'tutup': 22,
            'durasiJam': 2,
            'rooms': [
              {
                'id': 'room-1',
                'penuh': [14, 15],
                'jamMulai': [10, 16, 20],
              },
            ],
          },
        );
      case ['panel', 'studio', final id, ...final rest]:
        final empty = id == 'loft';
        if (role == null || role.team || !studioIds.contains(id)) {
          return (403, const {'error': 'Ini bukan studiomu.'});
        }
        final own = empty ? const <Json>[] : bookings;
        return switch (rest) {
          [''] => found(empty ? loft : find(studios, 'id', id)),
          ['notifikasi'] => (200, _notices),
          ['staf'] => (200, _members(role)),
          ['jadwal'] => (
            200,
            {
              'sesi': [
                for (final b in own)
                  if (on(b, query['tanggal']!) &&
                      const {
                        'aktif',
                        'sedang_main',
                        'selesai',
                        'tidak_datang',
                      }.contains(b['status']))
                    b,
              ],
              'ditutup': empty ? const <Json>[] : blocks,
            },
          ),
          ['bookings'] => (
            200,
            [
              for (final b in own)
                if (on(b, query['bulan']!)) b,
            ],
          ),
          ['bookings', final code] => found(find(own, 'kode', code)),
          ['ulasan'] => (200, empty ? const <Json>[] : reviews),
          ['pendapatan'] => (200, empty ? _noIncome : _income),
          _ => throw StateError('GET $path belum ada di server tiruan'),
        };
      case ['panel', 'tim', ...final rest]:
        if (role == null || !role.team) {
          return (403, const {'error': 'Halaman ini cuma buat tim Senada.'});
        }
        return switch (rest) {
          ['notifikasi'] => (200, _notices),
          ['bookings'] => (
            200,
            [
              for (final b in bookings)
                if (query['uid'] == b['uid'] ||
                    query['bulan'] != null && on(b, query['bulan']!))
                  b,
            ],
          ),
          ['bookings', final code] => found(find(bookings, 'kode', code)),
          ['pembayaran', 'dicek'] => (
            200,
            [
              for (final b in bookings)
                if (b['bayarTelat'] != null) b,
            ],
          ),
          ['refund'] => (
            200,
            [
              for (final b in bookings)
                if (b['refund'] != null) b,
            ],
          ),
          ['pencairan'] => (
            200,
            {'dari': '2026-12-14', 'sampai': '2026-12-20', 'studio': payouts},
          ),
          ['pencairan', 'riwayat'] => (200, [_pastPayout]),
          ['rekening'] => (
            200,
            [
              {
                'studioId': 'melodi',
                'bank': 'BCA',
                'nomor': '9988776655',
                'nama': 'Lina Hartono',
                'pengelola': 'Lina Hartono',
                'lama': null,
                'diajukanPada': ms(2026, 12, 26),
              },
            ],
          ),
          ['studios'] => (
            200,
            [
              for (final s in studios)
                {
                  ...s,
                  'rating': {'rata': 4.9, 'jumlah': 128},
                },
            ],
          ),
          ['pendaftaran'] => (200, applications),
          ['ulasan'] => (
            200,
            [
              for (final r in reviews)
                if (query['dilaporkan'] != '1' || r['dilaporkan'] == true) r,
            ],
          ),
          ['pengguna'] => (
            200,
            [
              for (final u in users)
                if (query['q'] == null || u['email'] == query['q']) u,
            ],
          ),
          ['bantuan'] => (
            200,
            [
              for (final t in tickets)
                if (t['status'] == query['status']) t,
            ],
          ),
          ['konten', final id] => (200, content[id]),
          ['anggota'] => (200, _members(role)),
          ['log'] => (
            200,
            [
              {
                'aktivitas': 'Membatalkan booking',
                'terkait': 'SND-2712-084',
                'nama': 'Ayu Lestari',
                'pada': ms(2026, 12, 27, 9),
              },
            ],
          ),
          _ => throw StateError('GET $path belum ada di server tiruan'),
        };
    }
    throw StateError('GET $path belum ada di server tiruan');
  }

  List<Json> _members(PanelRole role) => [
    {'uid': 'ayu', 'email': login.email, 'peran': role.key},
    {
      'uid': 'reza',
      'email': 'reza@senada.example',
      'peran': role.team ? 'keuangan' : 'resepsionis',
    },
  ];

  final List<Json> users = [
    {
      'uid': 'raka',
      'nama': 'Raka Pratama',
      'email': 'raka@email.example',
      'noHp': '081234567890',
      'dibuat': ms(2026, 3, 2),
      'diblokir': null,
    },
    {
      'uid': 'lukman',
      'nama': 'Lukman Hakim',
      'email': 'lukman@email.example',
      'noHp': '',
      'dibuat': ms(2026, 5, 2),
      'diblokir': {
        'alasan': 'Promosi atau spam',
        'oleh': 'Ayu Lestari',
        'pada': ms(2026, 12, 1),
      },
    },
  ];

  final List<Json> tickets = [
    {
      'id': 'tanya-1',
      'nama': 'Yoga Saputra',
      'email': 'yoga@email.example',
      'topik': 'Refund',
      'kode': 'SND-2812-022',
      'status': 'belum_dibalas',
      'petugas': null,
      'diubah': ms(2026, 12, 27, 9),
      'pesan': [
        {
          'dari': 'penyewa',
          'teks': 'Refundnya kapan masuk?',
          'pada': ms(2026, 12, 27, 9),
        },
      ],
    },
  ];

  final Map<String, Json?> content = {
    'banner': {
      'isi': [
        {
          'judul': 'Masih ada slot malam ini',
          'keterangan': 'Cek jam yang kosong',
          'tombol': 'Lihat Slot',
          'tujuan': 'pencarian',
          'gambar': null,
          'mulai': null,
          'selesai': null,
          'tampil': true,
        },
      ],
    },
    'faq': {
      'isi': [
        {
          'tanya': 'Boleh telat?',
          'jawab': 'Maksimal 15 menit.',
          'tampil': true,
        },
      ],
    },
    'syarat': {
      'versi': '0.1',
      'diubah': ms(2026, 12, 1),
      'isi': [
        {'judul': 'Booking', 'teks': 'Pembayaran pakai QRIS.'},
      ],
    },
    'privasi': null,
  };
}

const _rules = {
  'biayaLayanan': 5000,
  'biayaAplikasi': 2000,
  'ppn': 11,
  'komisi': 10,
  'batasBayarMenit': 5,
  'durasiJam': 2,
  'batasUbahHari': 1,
  'batasTelatMenit': 15,
  'maksHari': 7,
  'refundHariSama': false,
};

const _options = {
  'isi': {
    'kategori': ['Rehearsal', 'Podcast'],
    'fasilitas': ['AC', 'Wi-Fi'],
    'tipe': ['Regular', 'Deluxe', 'VIP'],
    'area': ['Jakarta Barat', 'Depok'],
  },
};

const _hours = {
  'seninKamis': [10, 22],
  'jumat': [10, 22],
  'akhirPekan': [10, 22],
};

final _notices = [
  {
    'judul': 'Refund baru masuk',
    'isi': 'SND-2812-022 · Raka Pratama',
    'kode': 'SND-2812-022',
    'dibaca': false,
    'pada': ms(2026, 12, 27, 13),
  },
];

final _pastPayout = {
  'id': 'cair-1',
  'studioId': 'akustika',
  'studioNama': 'Akustika Space',
  'dari': '2026-12-07',
  'sampai': '2026-12-13',
  'dibayar': 1080000,
  'rekening': {'bank': 'BCA', 'nomor': '1234567890', 'nama': 'Bagas Wirawan'},
  'status': 'terkirim',
  'alasan': null,
  'oleh': 'Reza Maulana',
  'dikirimPada': ms(2026, 12, 14, 9),
};

final Json _income = {
  'sewa': 2000000,
  'komisi': 200000,
  'diterima': 1800000,
  'minggu': [
    {
      'dari': '2026-12-14',
      'sampai': '2026-12-20',
      'sesi': 4,
      'sewa': 1200000,
      'komisi': 120000,
      'diterima': 1080000,
      'perTipe': {
        'Deluxe': {'sesi': 4, 'sewa': 1200000},
      },
      'perRoom': {'Room 1': 4},
      'status': 'menunggu',
    },
  ],
  'rekening': {
    'bank': 'BCA',
    'akhir': '890',
    'nama': 'Bagas Wirawan',
    'status': 'cocok',
    'alasan': null,
  },
  'berikutnya': {
    'sesi': 6,
    'potongan': 0,
    'dibayar': 1620000,
    'dikirim': '2026-12-28',
  },
  'pencairan': <Json>[],
};

final Json _noIncome = {
  'sewa': 0,
  'komisi': 0,
  'diterima': 0,
  'minggu': <Json>[],
  'rekening': null,
  'berikutnya': {
    'sesi': 0,
    'potongan': 0,
    'dibayar': 0,
    'dikirim': '2026-12-28',
  },
  'pencairan': <Json>[],
};

Json _payout(String id, String name, int rent, String status) => {
  'studioId': id,
  'studioNama': name,
  'sesi': 4,
  'sewa': rent,
  'komisi': rent ~/ 10,
  'potongan': 0,
  'dibayar': rent - rent ~/ 10,
  'rekening': {'bank': 'BCA', 'akhir': '890', 'nama': 'X', 'status': 'cocok'},
  'status': status,
};

Json _review(String code, int stars, String text) => {
  'kode': code,
  'uid': 'raka',
  'nama': 'Raka Pratama',
  'studioId': 'akustika',
  'studioNama': 'Akustika Space',
  'roomNama': 'Room 1',
  'tipe': 'Deluxe',
  'bintang': stars,
  'teks': text,
  'foto': <String>[],
  'dibuat': ms(2026, 12, 25, 9),
  'balasan': null,
  'dilaporkan': false,
  'laporan': <Json>[],
  'disembunyikan': null,
};

Json _gear(String name, String brand, int count, [String state = 'baik']) => {
  'nama': name,
  'merek': brand,
  'jumlah': count,
  'kategori': 'Instrumen',
  'kondisi': state,
};

Json room(int n, String type, int price, [List<Json> gear = const []]) => {
  'id': 'room-$n',
  'nama': 'Room $n',
  'tipe': type,
  'harga': price,
  'kapasitas': 6,
  'ukuran': '5 × 4 m',
  'dibuka': true,
  'alat': gear,
};

Json studio(String id, String name, List<Json> rooms, {String? closed}) => {
  'id': id,
  'nama': name,
  'pengelola': 'Bagas Wirawan',
  'area': 'Kemanggisan',
  'kota': 'Jakarta Barat',
  'alamat': 'Jl. Kemanggisan Raya No. 45',
  'tentang': 'Ruangan ber-AC, tinggal colok dan main.',
  'foto': ['/api/foto/1'],
  'rooms': rooms,
  'kategori': ['Rehearsal'],
  'fasilitas': ['AC'],
  'aturanStudio': ['Jangan merokok di dalam ruangan'],
  'whatsapp': '081200000000',
  'telepon': '',
  'jamBuka': _hours,
  'aktif': closed == null,
  'alasanNonaktif': closed,
  'rating': {'5': 120, '4': 8},
};

/// Membuka panel, lalu halaman [path].
Future<FakePanel> pumpPanel(
  WidgetTester tester, {
  PanelRole? role,
  String? path,
  FakePanel? server,
  Size size = const Size(1440, 1600),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final panel = server ?? FakePanel(role);
  await tester.pumpWidget(AdminApp(key: UniqueKey(), state: panel.state));
  await settle(tester);
  if (path != null) {
    tester.state<NavigatorState>(find.byType(Navigator).first).pushNamed(path);
    await settle(tester);
  }
  return panel;
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
  await tester.pump(const Duration(milliseconds: 400));
  await settle(tester);
}

/// Yang ada di dalam dialog, bukan di halaman di belakangnya.
Finder inDialog(Finder finder) =>
    find.descendant(of: find.byType(Dialog), matching: finder);

Finder field(String hint) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.hintText == hint,
);

/// Halaman dengan datanya muat di layar lebar dan sempit.
void fits(
  PanelRole role,
  List<String> paths, [
  Future<void> Function(WidgetTester, FakePanel)? then,
]) {
  for (final path in paths) {
    testWidgets('${role.name} $path muat di layar lebar dan sempit', (
      tester,
    ) async {
      for (final size in const [Size(1440, 1000), Size(700, 900)]) {
        final panel = await pumpPanel(
          tester,
          role: role,
          path: path == '/' ? null : path,
          size: size,
        );
        expect(tester.takeException(), isNull, reason: '$path $size');
        expect(
          find.byType(CircularProgressIndicator),
          findsNothing,
          reason: '$path selesai dimuat',
        );
        await then?.call(tester, panel);
        expect(tester.takeException(), isNull, reason: '$path lanjutan $size');
      }
    });
  }
}
