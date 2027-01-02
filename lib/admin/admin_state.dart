import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/api.dart';
import '../data/live_data.dart';
import '../models/dates.dart';
import '../models/order.dart';
import 'data/panel_bookings.dart';
import 'data/panel_content.dart';
import 'data/panel_gear.dart';
import 'data/panel_log.dart';
import 'data/panel_notices.dart';
import 'data/panel_partners.dart';
import 'data/panel_support.dart';

/// Bagian panel yang aksesnya diatur per peran.
enum PanelArea {
  booking,
  money,
  studios,
  users,
  places,
  content,
  rules,
  schedule,
  checkIn,
  tools,
  studioProfile,
  income,
  staff,
}

enum PanelAccess { none, view, edit }

/// Hak akses dari tabel "Yang bisa dilakukan tiap peran" di design.
enum PanelRole {
  admin('Admin utama', 'admin_utama', team: true),
  finance(
    'Keuangan',
    'keuangan',
    team: true,
    edit: {PanelArea.money},
    view: {PanelArea.booking, PanelArea.studios},
  ),
  support(
    'Layanan pengguna',
    'layanan',
    team: true,
    edit: {PanelArea.booking, PanelArea.users},
    view: {PanelArea.money, PanelArea.studios, PanelArea.content},
  ),
  partner(
    'Mitra & konten',
    'mitra_konten',
    team: true,
    edit: {PanelArea.studios, PanelArea.places, PanelArea.content},
    view: {PanelArea.booking},
  ),
  owner('Pemilik', 'pemilik'),
  manager(
    'Pengelola',
    'pengelola',
    edit: {
      PanelArea.booking,
      PanelArea.schedule,
      PanelArea.checkIn,
      PanelArea.tools,
      PanelArea.studioProfile,
    },
    view: {PanelArea.income},
  ),
  reception(
    'Resepsionis',
    'resepsionis',
    edit: {PanelArea.schedule, PanelArea.checkIn},
    view: {PanelArea.booking},
  ),
  operator(
    'Operator',
    'operator',
    edit: {PanelArea.tools},
    view: {PanelArea.schedule},
  );

  const PanelRole(
    this.label,
    this.key, {
    this.team = false,
    this.edit = const {},
    this.view = const {},
  });

  final String label;

  /// Namanya di server.
  final String key;

  /// Panel tim Senada, selain itu panel pemilik studio.
  final bool team;
  final Set<PanelArea> edit;
  final Set<PanelArea> view;

  static PanelRole of(String key) => values.firstWhere((r) => r.key == key);

  PanelAccess access(PanelArea? area) {
    if (area == null || this == admin || this == owner || edit.contains(area)) {
      return PanelAccess.edit;
    }
    return view.contains(area) ? PanelAccess.view : PanelAccess.none;
  }
}

class PanelAccount {
  const PanelAccount(this.name, this.email, this.role, this.studioIds);

  final String name;
  final String email;
  final PanelRole role;

  /// Studio yang bisa dibuka, kosong untuk tim Senada.
  final List<String> studioIds;
}

/// Orang yang punya akses ke panel.
class PanelMember {
  PanelMember.fromJson(Map<String, dynamic> json)
    : uid = json['uid'],
      email = json['email'],
      role = PanelRole.of(json['peran']);

  final String uid;
  final String email;
  final PanelRole role;
}

typedef _Json = Map<String, dynamic>;

/// Sesi dan data panel. Semua datanya dari server dan ikut berubah begitu
/// aplikasi penyewa atau panel lain mengubahnya.
class AdminState extends LiveData {
  AdminState(super.api, super.login, {this.now = wibNow});

  final DateTime Function() now;

  /// Sesi yang tersimpan di browser sedang dibuka.
  bool opening = true;
  bool _signedIn = false;

  /// Alasan akunnya diblokir.
  String? blockedReason;

  /// Kenapa sesinya belum bisa dibuka. Dicoba lagi otomatis.
  ApiError? sessionError;
  Timer? _retry;

  @override
  Future<void> openSession() async {
    _retry?.cancel();
    opening = login.verified;
    _signedIn = false;
    blockedReason = null;
    sessionError = null;
    _studioId = null;
    if (!login.verified) return;
    try {
      await api.send('POST', '/akun/masuk', const {});
      _signedIn = true;
    } on ApiError catch (error) {
      if (error.data['diblokir'] == true) {
        blockedReason = error.data['alasan'];
      } else if (error.status == 401) {
        await login.signOut();
      } else {
        sessionError = error;
        _retry = Timer(const Duration(seconds: 3), restart);
        return;
      }
    }
    opening = false;
  }

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  Future<void> refreshVerified() async {
    await login.reload();
    await restart();
  }

  // ---- Akun ----

  static const _mePath = '/panel/saya';

  /// Akun panel yang masuk, `null` kalau tidak punya akses. Perannya langsung
  /// ikut berubah kalau diganti.
  PanelAccount? get account {
    if (!_signedIn) return null;
    final me = read(_mePath, {'staf'}, _json);
    if (me == null) {
      // Mitra yang studionya belum disetujui cuma bisa membuka pendaftaran.
      return errorOf(_mePath)?.status == 403 && applicationsOfMine.isNotEmpty
          ? PanelAccount(
              applicationsOfMine.first.manager,
              login.email ?? '',
              PanelRole.owner,
              const [],
            )
          : null;
    }
    return PanelAccount(me['nama'], me['email'], PanelRole.of(me['peran']), [
      ...me['studioIds'] ?? const [],
    ]);
  }

  Future<void> rename(String name) => change(
    'PATCH',
    '/akun',
    body: {'nama': name.trim()},
    topics: const {'staf'},
  );

  PanelAccess access(PanelArea? area) =>
      account?.role.access(area) ?? PanelAccess.none;

  bool get _team => account?.role.team ?? false;
  String get _root => _team ? '/panel/tim' : '/panel/studio/$_currentId';

  /// Mengubah data di server. [path] dihitung dari panel yang sedang dibuka,
  /// mis. `/bookings/SND-2712-084/batal`.
  Future<dynamic> act(
    String method,
    String path,
    Set<String> topics, [
    Object? body,
  ]) => change(method, '$_root$path', body: body, topics: topics);

  static _Json _json(dynamic json) => json;

  /// Daftar dari server, kosong selama dimuat atau kalau bukan haknya.
  List<T> _list<T>(
    PanelArea? area,
    String path,
    Set<String> topics,
    T Function(_Json json) parse,
  ) => access(area) == PanelAccess.none
      ? const []
      : read(path, topics, (json) => [for (final item in json) parse(item)]) ??
            const [];

  List<PanelNotice> get notices => _list(
    _team ? PanelArea.booking : null,
    '$_root/notifikasi',
    const {'bookings', 'rekening', 'pendaftaran', 'ulasan', 'pencairan'},
    PanelNotice.fromJson,
  );

  /// Anggota tim Senada, atau staf [studio].
  List<PanelMember> get members => _list(
    _team ? PanelArea.rules : PanelArea.staff,
    _team ? '/panel/tim/anggota' : '$_root/staf',
    const {'staf'},
    PanelMember.fromJson,
  );

  /// Memberi akses, lalu mengirim tautan untuk membuat kata sandinya.
  Future<void> invite(String email, PanelRole role) async {
    await setRole(email, role);
    await login.sendPasswordReset(email.trim());
  }

  Future<void> setRole(String email, PanelRole role) => act(
    'PUT',
    _team ? '/anggota' : '/staf',
    const {'staf'},
    {'email': email.trim(), 'peran': role.key},
  );

  Future<void> removeMember(PanelMember member) => act(
    'DELETE',
    '${_team ? '/anggota' : '/staf'}/${member.uid}',
    const {'staf'},
  );

  // ---- Booking ----

  List<PanelBooking> bookingsIn(DateTime month) => _list(
    PanelArea.booking,
    '$_root/bookings?bulan=${dateKey(month).substring(0, 7)}',
    const {'bookings'},
    PanelBooking.fromJson,
  );

  /// Sesi bulan lalu sampai bulan depan, dari yang paling akhir.
  /// shortcut: dimuat utuh per bulan, pecah per halaman di server kalau
  /// bookingnya sudah ribuan sebulan.
  List<PanelBooking> get bookings {
    final (:year, :month) = (year: now().year, month: now().month);
    return [
      for (final offset in [1, 0, -1])
        ...bookingsIn(DateTime(year, month + offset)),
    ];
  }

  /// Isi lengkap satu booking, `null` kalau kodenya tidak ada.
  PanelBooking? booking(String code) =>
      access(PanelArea.booking) == PanelAccess.none ||
          !RegExp(r'^[\w-]+$').hasMatch(code)
      ? null
      : read('$_root/bookings/$code', const {
          'bookings',
        }, (json) => PanelBooking.fromJson(json));

  List<PanelBooking> bookingsOf(String uid) => _list(
    PanelArea.booking,
    '/panel/tim/bookings?uid=$uid',
    const {'bookings'},
    PanelBooking.fromJson,
  );

  /// Jam mulai yang masih kosong di room milik [booking] pada [date].
  List<int> freeHours(PanelBooking booking, DateTime date) =>
      read(
        '/studios/${booking.studioId}/jadwal?tanggal=${dateKey(date)}',
        const {'slots', 'studios'},
        (json) => DaySchedule.fromJson(json),
      )?.startsOf(booking.roomId) ??
      const [];

  /// Aturan yang berlaku untuk booking baru.
  Rules? get currentRules => read('/pendaftaran/aturan', const {
    'konten',
  }, (json) => Rules.fromJson(json));

  // ---- Uang ----

  /// Booking dengan uang yang masuk setelah batas bayar.
  List<PanelBooking> get latePayments => _list(
    PanelArea.money,
    '/panel/tim/pembayaran/dicek',
    const {'bookings'},
    PanelBooking.fromJson,
  );

  /// Booking yang punya refund, batas kirim terdekat dulu.
  List<PanelBooking> get refunds =>
      _list(
        PanelArea.money,
        '/panel/tim/refund?status=menunggu_rekening,menunggu,ditahan,gagal,terkirim',
        const {'bookings'},
        PanelBooking.fromJson,
      ).toList()..sort(
        (a, b) => (a.refund!.due ?? a.refund!.cancelledAt).compareTo(
          b.refund!.due ?? b.refund!.cancelledAt,
        ),
      );
  int refundCount(RefundStatus status) =>
      refunds.where((b) => b.refund!.status == status).length;

  _Json? get _payoutPlan => access(PanelArea.money) == PanelAccess.none
      ? null
      : read('/panel/tim/pencairan', const {
          'bookings',
          'rekening',
          'pencairan',
        }, _json);
  List<Payout> get payouts => [
    for (final payout in _payoutPlan?['studio'] ?? const [])
      Payout.fromJson(payout),
  ];

  /// Minggu sesi yang dicairkan, mis. `21–27 Des 2026`.
  String get payoutWeek => _payoutPlan == null
      ? ''
      : dateRangeLabel(
          DateTime.parse(_payoutPlan!['dari']),
          DateTime.parse(_payoutPlan!['sampai']),
        );
  List<PastPayout> get pastPayouts => _list(
    PanelArea.money,
    '/panel/tim/pencairan/riwayat',
    const {'pencairan'},
    PastPayout.fromJson,
  );
  List<AccountCheck> get accountChecks => _list(
    PanelArea.money,
    '/panel/tim/rekening',
    const {'rekening'},
    AccountCheck.fromJson,
  );

  // ---- Mitra dan pengguna ----

  List<PanelStudio> get studios => _list(
    PanelArea.studios,
    '/panel/tim/studios',
    const {'studios'},
    (json) => PanelStudio.fromJson(json['id'], json),
  );
  PanelStudio? studioOf(String id) =>
      studios.where((s) => s.id == id).firstOrNull;
  List<StudioApplication> get applications => _list(
    PanelArea.studios,
    '/panel/tim/pendaftaran',
    const {'pendaftaran'},
    StudioApplication.fromJson,
  );
  int get waitingApplications =>
      applications.where((a) => a.status == ApplicationStatus.review).length;

  /// Ulasan terbaru, atau cuma yang [reported].
  List<PanelReview> reviews({bool reported = false}) => _list(
    PanelArea.studios,
    '/panel/tim/ulasan${reported ? '?dilaporkan=1' : ''}',
    const {'ulasan'},
    PanelReview.fromJson,
  );

  List<PanelUser> get users => _list(
    PanelArea.users,
    '/panel/tim/pengguna',
    const {'users'},
    PanelUser.fromJson,
  );

  /// Satu pengguna, juga yang mendaftar sebelum 200 pengguna terbaru.
  PanelUser? user(String email) => _list(
    PanelArea.users,
    '/panel/tim/pengguna?q=${Uri.encodeQueryComponent(email)}',
    const {'users'},
    PanelUser.fromJson,
  ).firstOrNull;

  /// Percakapan, yang paling lama menunggu dulu.
  List<SupportTicket> tickets(TicketStatus status) => _list(
    PanelArea.users,
    '/panel/tim/bantuan?status=${status.key}',
    const {'percakapan'},
    SupportTicket.fromJson,
  );

  // ---- Isi aplikasi ----

  _Json? _content(String id) => access(PanelArea.content) == PanelAccess.none
      ? null
      : read(
          '/panel/tim/konten/$id',
          const {'konten'},
          // Server mengirim `null` kalau belum pernah diisi.
          (json) => json ?? const <String, dynamic>{},
        );

  List<PanelBanner> get banners => [
    for (final item in _content('banner')?['isi'] ?? const [])
      PanelBanner.fromJson(item),
  ];
  List<Faq> get faqs => [
    for (final item in _content('faq')?['isi'] ?? const []) Faq.fromJson(item),
  ];
  List<Policy> get policies => [
    for (final (slug, title) in const [
      ('syarat', 'Syarat & Ketentuan'),
      ('privasi', 'Kebijakan Privasi'),
    ])
      if (_content(slug) case final json? when json.isNotEmpty)
        Policy.fromJson(slug, title, json),
  ];

  Future<void> saveContent(String id, List<Object> items, {String? version}) =>
      act(
        'PUT',
        '/konten/$id',
        const {'konten'},
        {'isi': items, 'versi': ?version},
      );

  _Json? get _options =>
      read('/konten/pilihan', const {'konten'}, (json) => json['isi'] as _Json);
  List<String> options(OptionKind kind) => [
    ...?(_options?[kind.key] as List?)?.cast<String>(),
  ];
  Future<void> saveOptions(OptionKind kind, List<String> values) => act(
    'PUT',
    '/pilihan',
    const {'konten'},
    {..._options!, kind.key: values},
  );

  PanelRules? get rules => access(PanelArea.rules) == PanelAccess.none
      ? null
      : read('/panel/tim/aturan', const {
          'konten',
        }, (json) => PanelRules.fromJson(json));

  /// Tindakan terbaru dulu.
  List<LogEntry> get log => _list(PanelArea.rules, '/panel/tim/log', const {
    'log',
  }, LogEntry.fromJson);

  // ---- Panel studio ----

  String? _studioId;
  String get _currentId {
    final ids = account?.studioIds ?? const [];
    return ids.contains(_studioId) ? _studioId! : ids.firstOrNull ?? '-';
  }

  /// Studio yang bisa dibuka akun ini, yang belum termuat dilewati.
  List<PanelStudio> get ownStudios => [
    for (final id in account?.studioIds ?? const <String>[])
      ?read('/panel/studio/$id/', const {
        'studios',
      }, (json) => PanelStudio.fromJson(id, json)),
  ];

  /// Studio yang sedang dibuka. Cuma dipakai setelah [ownStudios] termuat.
  PanelStudio get studio {
    final own = ownStudios;
    return own.where((s) => s.id == _currentId).firstOrNull ?? own.first;
  }

  void openStudio(String id) {
    _studioId = id;
    notifyListeners();
  }

  /// Sesi dan jam yang ditutup pada [date].
  StudioDay? day(DateTime date) => read(
    '$_root/jadwal?tanggal=${dateKey(date)}',
    const {'bookings', 'slots'},
    (json) => StudioDay.fromJson(json),
  );

  /// Penyewa yang belum datang hari ini.
  List<PanelBooking> get arrivalsToday => [
    for (final b in day(now())?.sessions ?? const <PanelBooking>[])
      if (b.status == OrderStatus.active) b,
  ];

  List<PanelReview> get studioReviews => _list(
    PanelArea.studioProfile,
    '$_root/ulasan',
    const {'ulasan'},
    PanelReview.fromJson,
  );
  List<PanelReview> get unanswered =>
      studioReviews.where((r) => r.reply == null).toList();

  /// Alat yang perlu diservis beserta room-nya.
  List<(PanelRoom, Gear)> get gearInService => [
    for (final room in studio.rooms)
      for (final gear in room.gear)
        if (gear.condition != GearCondition.good) (room, gear),
  ];

  Income? income(DateTime month) => access(PanelArea.income) == PanelAccess.none
      ? null
      : read(
          '$_root/pendapatan?bulan=${dateKey(month).substring(0, 7)}',
          const {'bookings', 'pencairan', 'rekening'},
          (json) => Income.fromJson(json),
        );

  Future<void> saveStudio(Map<String, dynamic> values) =>
      act('PATCH', '/', const {'studios'}, values);
  Future<void> saveRoom(PanelRoom room, {bool? open}) => act(
    'PUT',
    '/rooms/${room.id ?? 'baru'}',
    const {'studios', 'slots'},
    {...room.json, 'dibuka': open ?? room.open},
  );

  /// Booking di [room] yang belum selesai, sampai bulan depan.
  List<PanelBooking> upcomingIn(PanelRoom room) => [
    for (final b in bookings)
      if (b.roomId == room.id && b.holdsSlot) b,
  ];
  Future<void> saveGear(PanelRoom room, List<Gear> gear) => act(
    'PUT',
    '/rooms/${room.id}/alat',
    const {'studios'},
    [for (final item in gear) item.json],
  );

  /// [password] diminta lagi supaya orang yang cuma meminjam laptop tidak bisa
  /// mengganti tujuan uangnya.
  Future<void> submitAccount(AccountDraft account, String password) async {
    await login.confirmPassword(password);
    await act('PUT', '/rekening', const {'rekening'}, account.json);
  }

  // ---- Pendaftaran mitra ----

  /// Pendaftaran milik akun ini, terbaru dulu.
  List<StudioApplication> get applicationsOfMine => _signedIn
      ? read(
              '/pendaftaran',
              const {'pendaftaran'},
              (json) => [
                for (final item in json) StudioApplication.fromJson(item),
              ],
            ) ??
            const []
      : const [];

  /// Pendaftaran terakhir yang belum jadi studio.
  StudioApplication? get registration =>
      switch (applicationsOfMine.firstOrNull) {
        final a? when a.status != ApplicationStatus.approved => a,
        _ => null,
      };

  /// Pendaftaran menggantikan panel selama belum ada studio yang bisa dibuka.
  bool get mustRegister =>
      account?.role == PanelRole.owner && account!.studioIds.isEmpty;

  /// Membuka pendaftaran baru, diisi dengan data [from] kalau mengajukan lagi.
  Future<void> startRegistration([StudioApplication? from]) async {
    final created = await change(
      'POST',
      '/pendaftaran',
      body: const {},
      topics: const {'pendaftaran'},
    );
    if (from != null) await _putRegistration(created['id'], from.json);
  }

  /// Menyimpan isian, sekaligus mengirimnya ke tim Senada kalau [submit].
  Future<void> saveRegistration(StudioApplication a, {bool submit = false}) =>
      _putRegistration(a.id, {...a.json, 'ajukan': submit});

  Future<void> _putRegistration(String id, Map<String, Object?> body) => change(
    'PUT',
    '/pendaftaran/$id',
    body: body,
    topics: const {'pendaftaran'},
  );
}

class AdminScope extends InheritedNotifier<AdminState> {
  const AdminScope({super.key, required super.notifier, required super.child});
}

extension AdminContext on BuildContext {
  AdminState get admin =>
      dependOnInheritedWidgetOfExactType<AdminScope>()!.notifier!;

  /// `null` kalau perannya cuma boleh melihat, jadi tombolnya nonaktif.
  VoidCallback? ifCanEdit(PanelArea area, VoidCallback action) =>
      admin.access(area) == PanelAccess.edit ? action : null;
}

final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
bool isEmail(String text) => _email.hasMatch(text.trim());

/// `Ayu Lestari` jadi `AL`
String initialsOf(String name) => name
    .split(' ')
    .where((word) => word.isNotEmpty)
    .take(2)
    .map((word) => word[0].toUpperCase())
    .join();
