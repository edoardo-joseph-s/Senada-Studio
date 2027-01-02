import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart';

import '../data/api.dart';
import '../data/live_data.dart';
import '../models/dates.dart';
import '../models/order.dart';
import '../models/review.dart';
import '../models/studio.dart';
import '../widgets/app_tab_bar.dart';

typedef Notice = ({
  String title,
  String text,
  String? orderCode,
  DateTime at,
  bool unread,
});

typedef SupportMessage = ({String text, DateTime at, bool mine});

/// Percakapan dengan tim Senada.
typedef SupportChat = ({
  String id,
  String topic,
  bool closed,
  List<SupportMessage> messages,
});

typedef PromoItem = ({
  String title,
  String text,
  String button,
  String target,
  String? photo,
});

/// State bersama semua halaman. Datanya dari server, yang di sini cuma pilihan
/// pengguna selama aplikasi terbuka.
class AppState extends LiveData {
  AppState(super.api, super.login, {this.now = wibNow});

  final DateTime Function() now;

  AppTab tab = AppTab.home;

  /// Tab Riwayat yang terbuka di Pesanan Saya.
  bool showHistory = false;

  /// Sudah masuk dan emailnya terverifikasi.
  bool signedIn = false;

  /// Alasan akunnya diblokir. Yang diblokir cuma bisa menghubungi tim Senada.
  String? blockedReason;

  /// Pemberitahuan S&K cukup muncul sekali selama aplikasi terbuka.
  bool termsShown = false;

  /// Menyetujui S&K waktu mendaftar, dicatat begitu akunnya aktif.
  bool agreedAtSignUp = false;

  /// Kota yang dipilih di Pilih Lokasi.
  String city = 'Jakarta Barat';

  /// Terisi setelah pengguna mengizinkan lokasi.
  LatLng? position;
  final recentSearches = <String>[];
  Timer? _expiry;

  @override
  Future<void> openSession() async {
    signedIn = false;
    blockedReason = null;
    if (!login.verified) return;
    try {
      await api.send('POST', '/akun/masuk', const {});
      if (agreedAtSignUp) {
        final terms = await api.send('GET', '/konten/syarat');
        await api.send('PATCH', '/akun', {'setujuVersi': terms['versi']});
        agreedAtSignUp = false;
      }
      signedIn = true;
    } on ApiError catch (error) {
      if (error.data['diblokir'] == true) {
        signedIn = true;
        blockedReason = error.data['alasan'];
      } else if (error.status == 0 && !_disposed) {
        // Sesinya masih ada di ponsel, servernya saja yang belum terjangkau.
        Timer(const Duration(seconds: 3), () => _disposed ? null : restart());
      } else if (error.status == 401) {
        await login.signOut();
      }
    }
  }

  void selectTab(AppTab value) {
    tab = value;
    notifyListeners();
  }

  void openOrders({bool history = false}) {
    tab = AppTab.orders;
    showHistory = history;
    notifyListeners();
  }

  void selectCity(String value) {
    city = value;
    notifyListeners();
  }

  void setPosition(LatLng value) {
    position = value;
    notifyListeners();
  }

  void rememberSearch(String query) {
    recentSearches
      ..remove(query)
      ..insert(0, query);
    notifyListeners();
  }

  // ---- Akun ----

  Map<String, dynamic> get _profile =>
      (signedIn && blockedReason == null
          ? read('/akun', {'users'}, _asMap)
          : null) ??
      const {};

  String get name => _profile['nama'] ?? '';
  String get email => login.email ?? '';
  String get phone => _profile['noHp'] ?? '';
  String? get photo => _profile['foto'];

  /// Versi S&K terbaru yang belum disetujui, atau `null` kalau tidak ada.
  String? get newTermsVersion {
    final version = legalText('syarat')?.version;
    return _profile.isEmpty || version == _profile['setujuVersi']
        ? null
        : version;
  }

  Future<void> updateProfile(Map<String, Object?> values) =>
      change('PATCH', '/akun', body: values, topics: {'users'});

  Future<void> acceptTerms(String version) =>
      updateProfile({'setujuVersi': version});

  bool notifies(String kind) => _profile['notif']?[kind] != false;

  /// [password] diminta lagi karena tidak bisa dibatalkan.
  Future<void> deleteAccount(String password) async {
    await login.confirmPassword(password);
    await api.send('DELETE', '/akun');
    await login.signOut();
  }

  /// Mengunggah foto dan mengembalikan alamatnya.
  Future<String> uploadPhoto(Uint8List bytes) async =>
      (await api.send('POST', '/foto', bytes))['url'];

  // ---- Studio ----

  String get _studiosPath => position == null
      ? '/studios'
      : '/studios?lat=${position!.latitude}&lng=${position!.longitude}';

  static const _studioTopics = {'studios', 'slots'};
  static List<Studio> _cards(dynamic json) => [
    for (final item in json) Studio.card(item),
  ];

  /// Semua studio yang tampil, `null` selama belum termuat.
  /// Selama jarak dari posisi baru dihitung, yang lama tetap tampil.
  List<Studio>? get studios =>
      read(_studiosPath, _studioTopics, _cards) ??
      (position == null ? null : read('/studios', _studioTopics, _cards));

  /// Kota studio yang paling dekat dari [position].
  String? get nearestCity {
    final from = position;
    if (from == null) return null;
    String? city;
    var shortest = double.infinity;
    for (final studio in studios ?? const <Studio>[]) {
      if ((studio.lat, studio.lng) case (final lat?, final lng?)) {
        final meters = const Distance()(from, LatLng(lat, lng));
        if (meters < shortest) (city, shortest) = (studio.city, meters);
      }
    }
    return city;
  }

  ApiError? get studiosError => errorOf(_studiosPath);

  /// Termasuk yang sedang tutup. Urutannya mengikuti [ids].
  List<Studio>? _studiosById(List<String> ids) {
    if (ids.isEmpty) return const [];
    final found = read(
      '/studios?id=${ids.join(',')}'
      '${position == null ? '' : _studiosPath.replaceFirst('/studios?', '&')}',
      _studioTopics,
      _cards,
    );
    return found == null
        ? null
        : [for (final id in ids) ...found.where((s) => s.id == id)];
  }

  Studio? studio(Studio from) => read(
    '/studios/${from.id}',
    _studioTopics,
    (json) => Studio.detail(
      json,
      card: studios?.where((s) => s == from).firstOrNull ?? from,
    ),
  );
  ApiError? studioError(Studio studio) => errorOf('/studios/${studio.id}');

  String _schedulePath(Studio studio, DateTime date) =>
      '/studios/${studio.id}/jadwal?tanggal=${dateKey(date)}';
  DaySchedule? schedule(Studio studio, DateTime date) => read(
    _schedulePath(studio, date),
    _studioTopics,
    (json) => DaySchedule.fromJson(json),
  );
  ApiError? scheduleError(Studio studio, DateTime date) =>
      errorOf(_schedulePath(studio, date));

  static List<Review> _reviews(dynamic json) => [
    for (final item in json) Review.fromJson(item),
  ];
  List<Review>? reviews(Studio studio) =>
      read('/studios/${studio.id}/ulasan', {'ulasan'}, _reviews);

  List<String> get _savedIds => [...?_profile['favorit']];

  /// `null` selama belum termuat. Yang terakhir disimpan paling atas.
  List<Studio>? get saved =>
      signedIn && blockedReason == null && _profile.isEmpty
      ? null
      : _studiosById(_savedIds.reversed.toList());
  ApiError? get savedError => errorOf('/akun');

  bool isSaved(Studio studio) => _savedIds.contains(studio.id);

  Future<void> toggleSaved(Studio studio) async {
    // Langsung berubah di layar, lalu disamakan lagi dengan jawaban server.
    final ids = _profile['favorit'] as List?;
    final remove = isSaved(studio);
    remove ? ids?.remove(studio.id) : ids?.add(studio.id);
    notifyListeners();
    try {
      await api.send(remove ? 'DELETE' : 'PUT', '/akun/favorit/${studio.id}');
    } finally {
      touch({'users'});
    }
  }

  List<({Studio studio, DateTime at})>? get viewed {
    final items = _profile['dilihat'] as List? ?? const [];
    final found = _studiosById([for (final item in items) item['studioId']]);
    return found == null
        ? null
        : [
            for (final item in items)
              for (final studio in found.where((s) => s.id == item['studioId']))
                (studio: studio, at: wib(item['pada'])),
          ];
  }

  /// Riwayat saja, jadi tidak apa-apa kalau gagal.
  void markViewed(Studio studio) {
    if (!signedIn || blockedReason != null) return;
    change('PUT', '/akun/dilihat/${studio.id}', topics: {'users'}).ignore();
  }

  Future<void> reportReview(Review review, String reason) =>
      api.send('POST', '/ulasan/${review.code}/lapor', {'alasan': reason});

  // ---- Pesanan ----

  Rules? get rules =>
      read('/konten/aturan', {'konten'}, (json) => Rules.fromJson(json));

  /// `null` selama belum termuat.
  List<Order>? get orders {
    _expiry?.cancel();
    if (!signedIn || blockedReason != null) return const [];
    final orders = read('/bookings', {
      'bookings',
    }, (json) => [for (final item in json) Order.fromJson(item)]);
    for (final order in orders ?? const <Order>[]) {
      if (order.status == OrderStatus.unpaid) {
        if (order.payBefore.isAfter(now())) {
          _expiry = Timer(
            order.payBefore.difference(now()),
            () => touch({'bookings'}),
          );
        } else {
          order.status = OrderStatus.expired;
        }
      }
    }
    return orders;
  }

  ApiError? get ordersError => errorOf('/bookings');

  Order? get unpaidOrder =>
      orders?.where((o) => o.status == OrderStatus.unpaid).firstOrNull;

  /// Keadaan terbaru dari pesanan yang sedang dibuka.
  Order latest(Order order) =>
      orders?.where((o) => o.code == order.code).firstOrNull ?? order;

  static const _orderTopics = {'bookings', 'slots'};

  Future<Order> _order(Order order, String action, [Object? body]) async =>
      Order.fromJson(
        await change(
          'POST',
          '/bookings/${order.code}/$action',
          body: body ?? const {},
          topics: _orderTopics,
        ),
      );

  Future<Order> createOrder(
    Studio studio,
    Room room,
    DateTime start,
    String note,
  ) async => Order.fromJson(
    await change(
      'POST',
      '/bookings',
      body: {
        'studioId': studio.id,
        'roomId': room.id,
        'tanggal': dateKey(start),
        'jam': start.hour,
        'catatan': note,
      },
      topics: _orderTopics,
    ),
  );

  /// Isi QRIS. `image` dipakai kalau penyedianya cuma memberi gambar.
  Future<({String? text, String? image})> paymentQr(Order order) async {
    final json = await api.send('POST', '/bookings/${order.code}/qris');
    return (text: json['isi'] as String?, image: json['gambar'] as String?);
  }

  Future<Order> checkPayment(Order order) => _order(order, 'cek-bayar');

  Future<Order> reschedule(Order order, DateTime start) =>
      _order(order, 'jadwal', {'tanggal': dateKey(start), 'jam': start.hour});

  Future<Order> cancelOrder(
    Order order, {
    String reason = '',
    RefundAccount? account,
  }) => _order(order, 'batal', {'alasan': reason, 'rekening': account?.json});

  Future<Order> sendRefundAccount(Order order, RefundAccount account) =>
      _order(order, 'rekening', account.json);

  Future<Order> reportArrival(Order order) => _order(order, 'lapor-datang');

  /// Nomor WhatsApp dan telepon studio, kosong kalau belum diisi.
  Future<({String whatsapp, String phone})> contact(Order order) async {
    final json = (await api.send('GET', '/bookings/${order.code}'))['kontak'];
    return (
      whatsapp: json['whatsapp'] as String? ?? '',
      phone: json['telepon'] as String? ?? '',
    );
  }

  List<Review>? get myReviews => signedIn && blockedReason == null
      ? read('/ulasan', {'ulasan'}, _reviews)
      : const [];

  Future<void> addReview(
    Order order, {
    required int stars,
    required String text,
    required List<String> photos,
  }) => change(
    'POST',
    '/bookings/${order.code}/ulasan',
    body: {'bintang': stars, 'teks': text, 'foto': photos},
    topics: {'bookings', 'ulasan', 'studios'},
  );

  // ---- Notifikasi dan bantuan ----

  List<Notice>? get notices => signedIn && blockedReason == null
      ? read(
          '/akun/notifikasi',
          {'bookings', 'percakapan', 'users'},
          (json) => [
            for (final item in json)
              (
                title: item['judul'] as String,
                text: item['isi'] as String,
                orderCode: item['kode'] as String?,
                at: wib(item['pada']),
                unread: item['dibaca'] == false,
              ),
          ],
        )
      : const [];

  Future<void> markNoticesRead() async {
    if (notices?.any((n) => n.unread) ?? false) {
      await change('POST', '/akun/notifikasi/dibaca', topics: {'users'});
    }
  }

  static SupportChat _chat(dynamic json) => (
    id: json['id'],
    topic: json['topik'],
    closed: json['status'] == 'selesai',
    messages: [
      for (final item in json['pesan'])
        (
          text: item['teks'],
          at: wib(item['pada']),
          mine: item['dari'] == 'penyewa',
        ),
    ],
  );

  List<SupportChat>? get supportChats => signedIn
      ? read('/bantuan', {
          'percakapan',
        }, (json) => [for (final item in json) _chat(item)])
      : const [];

  /// Membuka percakapan baru dan mengembalikan id-nya.
  Future<String> askSupport(String topic, String text, {Order? order}) async =>
      (await change(
        'POST',
        '/bantuan',
        body: {'topik': topic, 'pesan': text, 'kode': order?.code},
        topics: {'percakapan'},
      ))['id'];

  Future<void> replySupport(String id, String text) => change(
    'POST',
    '/bantuan/$id/pesan',
    body: {'pesan': text},
    topics: {'percakapan'},
  );

  // ---- Konten ----

  /// Kategori, fasilitas, tipe, dan kota yang diatur di panel.
  List<String> choices(String kind) => [
    ...?read('/konten/pilihan', {'konten'}, _asMap)?['isi'][kind],
  ];

  List<PromoItem> get banners =>
      read(
        '/konten/banner',
        {'konten'},
        (json) => [
          for (final item in json['isi'])
            (
              title: item['judul'] as String,
              text: item['keterangan'] as String,
              button: item['tombol'] as String,
              target: item['tujuan'] as String,
              photo: item['gambar'] as String?,
            ),
        ],
      ) ??
      const [];

  List<({String question, String answer})>? get faq => read(
    '/konten/faq',
    {'konten'},
    (json) => [
      for (final item in json['isi'])
        (question: item['tanya'] as String, answer: item['jawab'] as String),
    ],
  );

  /// [id] `syarat` atau `privasi`.
  ({String version, List<({String title, String text})> sections})? legalText(
    String id,
  ) => read(
    '/konten/$id',
    {'konten'},
    (json) => (
      version: json['versi'] as String,
      sections: [
        for (final item in json['isi'])
          (title: item['judul'] as String, text: item['teks'] as String),
      ],
    ),
  );

  static Map<String, dynamic> _asMap(dynamic json) => json;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _expiry?.cancel();
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState super.notifier,
    required super.child,
  });
}

extension AppStateContext on BuildContext {
  /// Widget yang memanggil ini di `build` ikut dirender ulang saat berubah.
  AppState get app => dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
