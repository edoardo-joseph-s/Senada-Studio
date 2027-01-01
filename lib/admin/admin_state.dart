import 'package:material_ui/material_ui.dart';

import '../models/dates.dart';
import '../models/order.dart';
import '../models/studio.dart';
import 'data/panel_accounts.dart';
import 'data/panel_bookings.dart';
import 'data/panel_content.dart';
import 'data/panel_gear.dart';
import 'data/panel_log.dart';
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
  admin('Admin utama', team: true),
  finance(
    'Keuangan',
    team: true,
    edit: {PanelArea.money},
    view: {PanelArea.booking, PanelArea.studios},
  ),
  support(
    'Layanan pengguna',
    team: true,
    edit: {PanelArea.booking, PanelArea.users},
    view: {PanelArea.money, PanelArea.studios, PanelArea.content},
  ),
  partner(
    'Mitra & konten',
    team: true,
    edit: {PanelArea.studios, PanelArea.places, PanelArea.content},
    view: {PanelArea.booking},
  ),
  owner('Pemilik'),
  manager(
    'Pengelola',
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
    edit: {PanelArea.schedule, PanelArea.checkIn},
    view: {PanelArea.booking},
  ),
  operator('Operator', edit: {PanelArea.tools}, view: {PanelArea.schedule});

  const PanelRole(
    this.label, {
    this.team = false,
    this.edit = const {},
    this.view = const {},
  });

  final String label;

  /// Panel tim Senada, selain itu panel pemilik studio.
  final bool team;
  final Set<PanelArea> edit;
  final Set<PanelArea> view;

  PanelAccess access(PanelArea? area) {
    if (area == null || this == admin || this == owner || edit.contains(area)) {
      return PanelAccess.edit;
    }
    return view.contains(area) ? PanelAccess.view : PanelAccess.none;
  }
}

class PanelAccount {
  const PanelAccount(this.name, this.email, this.role);

  final String name;
  final String email;
  final PanelRole role;
}

/// Orang yang punya akses atau undangan ke panel.
class PanelMember {
  PanelMember(
    this.account, {
    this.twoStep = true,
    this.lastSignIn = '—',
    this.invited = false,
    this.employer = '',
  });

  PanelAccount account;

  /// Pemilik studio tempatnya bekerja, kosong untuk tim Senada.
  final String employer;

  /// Pemilik studio yang bisa dibukanya.
  /// shortcut: dicocokkan lewat nama, jadi dua pemilik bernama sama akan
  /// saling melihat studionya. Pakai id akun saat datanya dari backend.
  String get owner => account.role == PanelRole.owner ? account.name : employer;
  bool twoStep;
  String lastSignIn;

  /// Belum menerima undangannya.
  bool invited;
}

/// Pilihan notifikasi di Pengaturan studio.
class StudioAlert {
  StudioAlert(this.title, this.via);

  final String title;
  final String via;
  bool on = true;
}

class PanelInvite {
  const PanelInvite(this.account, {required this.from, required this.place});

  final PanelAccount account;
  final String from;

  /// Tempat bergabung, mis. `Tim Senada` atau nama studio.
  final String place;
}

enum SignInResult { ok, wrong, locked, noAccess }

/// Sesi dan data panel.
/// shortcut: semua data di memori, hilang saat halaman dimuat ulang dan belum
/// terhubung ke aplikasi mobile. Ganti dengan panggilan ke backend `/api/panel`.
class AdminState extends ChangeNotifier {
  AdminState({DateTime Function()? clock})
    : now = clock ?? (() => DateTime(2026, 12, 27, 13, 40));

  /// Waktu contoh dari design, supaya cocok dengan datanya.
  final DateTime Function() now;

  static const maxAttempts = 5;

  PanelAccount? _account;
  final _accounts = {for (final a in panelAccounts) a.email: a};
  final _passwords = <String, String>{};
  final _attempts = <String, int>{};
  final _rememberedEmails = <String>{};

  PanelAccount? get account => _account;
  PanelAccount? accountOf(String email) => _accounts[_key(email)];

  /// Perangkat yang sudah diingat tidak diminta kode lagi.
  bool isRemembered(String email) => _rememberedEmails.contains(_key(email));
  int attemptsLeft(String email) => maxAttempts - (_attempts[_key(email)] ?? 0);

  static String _key(String email) => email.trim().toLowerCase();

  /// Cek email dan kata sandi. Akunnya baru masuk lewat [signIn].
  SignInResult checkPassword(String email, String password) {
    final key = _key(email);
    if (attemptsLeft(key) <= 0) return SignInResult.locked;
    if (password != (_passwords[key] ?? temporaryPassword)) {
      _attempts[key] = (_attempts[key] ?? 0) + 1;
      return attemptsLeft(key) <= 0 ? SignInResult.locked : SignInResult.wrong;
    }
    if (renterEmails.contains(key)) return SignInResult.noAccess;
    if (!_accounts.containsKey(key)) {
      _attempts[key] = (_attempts[key] ?? 0) + 1;
      return SignInResult.wrong;
    }
    _attempts.remove(key);
    return SignInResult.ok;
  }

  void signIn(PanelAccount account, {bool remember = false}) {
    _accounts[_key(account.email)] = account;
    if (remember) _rememberedEmails.add(_key(account.email));
    _account = account;
    _studio = null;
    for (final m in members.where((m) => m.account.email == account.email)) {
      m
        ..account = account
        ..invited = false
        ..twoStep = true
        ..lastSignIn = 'Hari ini, ${now().timeLabel}';
    }
    notifyListeners();
  }

  late final members = [
    for (final account in panelAccounts)
      PanelMember(
        account,
        employer: account.role.team ? '' : 'Bagas Wirawan',
        twoStep: account.role != PanelRole.partner,
        lastSignIn: switch (account.role) {
          PanelRole.admin => 'Hari ini, 08:52',
          PanelRole.finance => 'Hari ini, 09:10',
          PanelRole.support => 'Hari ini, 12:03',
          _ => '26 Des, 17:40',
        },
      ),
    PanelMember(teamInvite.account, invited: true),
  ];

  bool isMember(String email) =>
      members.any((m) => m.account.email == _key(email));

  /// Undangan untuk [email], atau undangan contoh kalau emailnya kosong.
  PanelInvite? inviteFor(String email) {
    final key = _key(email);
    if (key == studioInvite.account.email) return studioInvite;
    final account = members
        .where((m) => m.invited && (key.isEmpty || m.account.email == key))
        .firstOrNull
        ?.account;
    if (account == null) return null;
    if (account.role == PanelRole.owner) {
      return PanelInvite(account, from: 'Tim Senada', place: 'Senada Studio');
    }
    final sample = account.role.team ? teamInvite : studioInvite;
    return PanelInvite(account, from: sample.from, place: sample.place);
  }

  void invite(String email, PanelRole role) =>
      act('Mengundang ${_key(email)}', _membersPage(role), () {
        final key = _key(email);
        members.add(
          PanelMember(
            PanelAccount(key.split('@').first, key, role),
            invited: true,
            employer: role.team ? '' : studio.manager,
          ),
        );
      });

  bool canInviteOwner(String email) {
    final role = members
        .where((m) => m.account.email == _key(email))
        .firstOrNull
        ?.account
        .role;
    return role == null || role == PanelRole.owner;
  }

  /// Mengundang mitra mendaftarkan studionya.
  void inviteStudio(String name, String email) =>
      act('Mengundang studio $name', 'Studio', () {
        final key = _key(email);
        if (!isMember(key)) {
          members.add(
            PanelMember(PanelAccount('', key, PanelRole.owner), invited: true),
          );
        }
        applications.add(
          StudioApplication(email: key, name: name, submittedAt: now()),
        );
      });

  /// Pendaftaran milik akun ini yang belum selesai.
  StudioApplication? get registration => applications
      .where((a) => a.email == _account?.email && !a.opened)
      .lastOrNull;

  /// Pendaftaran menggantikan panel selama belum ada studio yang bisa dibuka,
  /// dan sekali saat hasilnya disetujui.
  bool get mustRegister =>
      _account?.role == PanelRole.owner &&
      (ownStudios.isEmpty ||
          registration?.status == ApplicationStatus.approved);

  void startRegistration() => change(
    () => applications.add(
      StudioApplication(email: _account!.email, submittedAt: now()),
    ),
  );

  /// Nama studio jadi alamat halamannya, jadi tidak boleh kembar.
  bool isStudioNameTaken(String name, StudioApplication application) {
    final slug = slugOf(name.trim());
    return studios.any((s) => s.slug == slug) ||
        applications.any(
          (a) => a != application && a.waiting && slugOf(a.name) == slug,
        );
  }

  /// shortcut: kotanya ditebak dari alamat. Ambil dari titik peta setelah ada
  /// peta di isiannya.
  void submitRegistration(StudioApplication application) => change(() {
    application
      ..name = application.name.trim()
      ..manager = _account!.name
      ..status = ApplicationStatus.review
      ..submittedAt = now()
      ..fixes = []
      ..message = ''
      ..checked.clear();
    if (application.area.isEmpty) {
      application.area =
          areas.keys
              .where((area) => application.address.contains(area))
              .firstOrNull ??
          areas.keys.first;
    }
  });

  void openApproved(StudioApplication application) => change(() {
    application.opened = true;
    _studio = ownStudios.firstWhere((s) => s.name == application.name);
  });

  void changeRole(PanelMember member, PanelRole role) {
    final old = member.account;
    act(
      'Mengganti peran ${old.name} jadi ${role.label}',
      _membersPage(role),
      () {
        member.account = PanelAccount(old.name, old.email, role);
        if (!member.invited) _accounts[old.email] = member.account;
      },
    );
  }

  /// Akunnya ikut dihapus supaya tidak bisa masuk lagi.
  void removeMember(PanelMember member) {
    final account = member.account;
    act(
      member.invited
          ? 'Membatalkan undangan ${account.email}'
          : 'Mencabut akses ${account.name}',
      _membersPage(account.role),
      () {
        members.remove(member);
        _accounts.remove(account.email);
        _rememberedEmails.remove(account.email);
      },
    );
  }

  static String _membersPage(PanelRole role) =>
      role.team ? 'Tim & Akses' : 'Staf';

  void signOut() {
    _account = null;
    notifyListeners();
  }

  /// Kata sandi baru juga membuka akun yang terkunci.
  void setPassword(String email, String password) {
    _passwords[_key(email)] = password;
    _attempts.remove(_key(email));
  }

  PanelAccess access(PanelArea? area) =>
      _account?.role.access(area) ?? PanelAccess.none;

  final bookings = sampleBookings();
  late final refunds = sampleRefunds(bookings);
  final payouts = samplePayouts();

  final studios = sampleStudios();
  final banners = sampleBanners();
  final autoNotices = sampleAutoNotices();
  final promos = samplePromos();
  final faqs = sampleFaqs();
  final policies = samplePolicies();
  final areas = sampleAreas();
  final categories = sampleOptions([
    'Rehearsal',
    'Recording',
    'Podcast',
    'Mixing',
  ]);
  final roomTypes = sampleOptions(['Regular', 'Deluxe', 'VIP']);
  final facilities = sampleOptions(['AC', 'Wi-Fi', 'Parkir', 'Operator']);

  int studiosIn(String area) =>
      studios.where((s) => s.published && s.info.city.startsWith(area)).length;
  final applications = sampleApplications();
  late final users = sampleUsers(bookings);
  final reviews = sampleReviews();

  int get reportedReviews => reviews.where((r) => r.report != null).length;
  int get waitingApplications => applications.where((a) => a.waiting).length;
  List<PanelBooking> bookingsOf(PanelUser user) =>
      bookings.where((b) => b.email == user.email).toList();

  /// Potongan Senada dari sesi yang sudah dipesan, dalam persen. Aturan baru
  /// di [rules] cuma berlaku untuk booking berikutnya.
  final commissionPercent = 10;
  PanelRules rules = PanelRules.sample();

  final tickets = sampleTickets();
  int get openTickets =>
      tickets.where((t) => t.status == TicketStatus.open).length;

  /// Perangkat contoh di Akun Saya.
  bool tabletSignedIn = true;

  PanelStudio? _studio;

  /// Studio milik akun yang masuk, atau milik pemilik tempatnya bekerja.
  List<PanelStudio> get ownStudios {
    final owner = members
        .where((m) => m.account.email == _account?.email)
        .firstOrNull
        ?.owner;
    return studios.where((s) => s.manager == owner).toList();
  }

  /// Orang yang bisa membuka panel [studio].
  List<PanelMember> get staff =>
      members.where((m) => m.owner == studio.manager).toList();

  List<PanelReview> get studioReviews =>
      reviews.where((r) => r.studio == studio.name && !r.hidden).toList();
  List<PanelReview> get unanswered =>
      studioReviews.where((r) => r.reply == null).toList();

  /// Alat yang perlu diservis beserta room-nya.
  List<(PanelRoom, Gear)> get gearInService => [
    for (final room in studio.rooms)
      for (final gear in room.gear)
        if (gear.condition != GearCondition.good) (room, gear),
  ];

  /// Booking aktif yang belum mulai di [room].
  List<PanelBooking> upcomingIn(PanelRoom room) => studioBookings
      .where((b) => b.room == room.name && b.status == OrderStatus.active)
      .toList();

  /// Pendapatan per minggu, terbaru dulu.
  List<StudioWeek> get incomeWeeks {
    final monday = now().dateOnly.addDays(1 - now().weekday);
    final sessions = <String, (int, int)>{};
    for (var day = 0; day < 7; day++) {
      for (final b in studioSessions(monday.addDays(day))) {
        final type = b.studio.room.replaceAll(' Room', '');
        final (count, rent) = sessions[type] ?? (0, 0);
        sessions[type] = (count + 1, rent + b.pricing.rent);
      }
    }
    return [
      if (sessions.isNotEmpty) StudioWeek(monday, sessions),
      if (studio == studios.first) ...akustikaWeeks,
    ];
  }

  /// Menyimpan isian studio, lalu menampilkannya kalau sudah lengkap.
  void saveStudio(VoidCallback update) => change(() {
    update();
    if (studio.missing.isEmpty) studio.published = true;
  });

  /// Rekening baru ditahan sampai diperiksa tim Senada.
  void submitAccount(String label, String holder) => change(() {
    final account = studio.account;
    if (account.status == AccountStatus.ok) account.previous = account.label;
    account
      ..label = label
      ..holder = holder
      ..status = AccountStatus.checking;
    for (final payout in payouts.where((p) => p.studio == studio.name)) {
      payout.held = true;
    }
  });

  final studioAlerts = [
    StudioAlert('Ada booking baru', 'Aplikasi dan email'),
    StudioAlert('Jadwal diubah atau dibatalkan', 'Aplikasi dan email'),
    StudioAlert('Penyewa telat 10 menit', 'Aplikasi'),
    StudioAlert('Ada ulasan baru', 'Email'),
    StudioAlert('Pencairan terkirim', 'Email'),
  ];

  /// Studio yang sedang dibuka di panel studio.
  PanelStudio get studio => _studio ?? ownStudios.first;
  void openStudio(String name) =>
      change(() => _studio = ownStudios.firstWhere((s) => s.name == name));

  /// Booking yang sudah dibayar di [studio].
  List<PanelBooking> get studioBookings => bookings
      .where((b) => b.paidAt != null && b.studio.slug == studio.slug)
      .toList();

  /// Sesi di [studio] pada tanggal [day], dari yang paling pagi.
  List<PanelBooking> studioSessions(DateTime day) =>
      studioBookings
          .where(
            (b) =>
                b.status != OrderStatus.cancelled &&
                b.start.dateOnly == day.dateOnly,
          )
          .toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  /// Penyewa yang belum datang hari ini.
  List<PanelBooking> get arrivalsToday =>
      studioSessions(now())
          .where((b) => b.status == OrderStatus.active && !b.isPlaying)
          .toList();

  final blocks = [
    RoomBlock(
      'akustika-space',
      'Room 3',
      DateTime(2026, 12, 27, 16),
      DateTime(2026, 12, 27, 18),
      'Servis AC',
    ),
  ];

  PanelBooking? booking(String? code) =>
      bookings.where((b) => b.code == code).firstOrNull;
  PanelRefund? refundOf(PanelBooking booking) =>
      refunds.where((r) => r.booking == booking).firstOrNull;
  int refundCount(RefundStatus status) =>
      refunds.where((r) => r.status == status).length;

  /// Apakah ruangan buka dan masih kosong untuk satu sesi mulai [start].
  bool isFree(
    Studio studio,
    String room,
    DateTime start, {
    PanelBooking? except,
  }) {
    final end = start.add(const Duration(hours: sessionHours));
    final own = studios.where((s) => s.slug == studio.slug).firstOrNull;
    return (own == null ||
            own.isOpen(start, end) &&
                !own.rooms.any((r) => r.name == room && !r.open)) &&
        !isTaken(studio.slug, room, start, end, except: except);
  }

  /// Ada booking atau jam yang diblokir di antara [from] dan [to].
  bool isTaken(
    String studio,
    String room,
    DateTime from,
    DateTime to, {
    PanelBooking? except,
  }) =>
      bookings.any(
        (b) =>
            b != except &&
            b.status.holdsSlot &&
            b.studio.slug == studio &&
            b.room == room &&
            b.start.isBefore(to) &&
            from.isBefore(b.end),
      ) ||
      blocks.any(
        (b) =>
            b.studio == studio &&
            b.room == room &&
            b.from.isBefore(to) &&
            from.isBefore(b.to),
      );

  void cancelBooking(
    PanelBooking booking, {
    String reason = '',
    int refund = 0,
  }) => act('Membatalkan booking', booking.code, () {
    booking.status = OrderStatus.cancelled;
    if (refund == 0) return;
    refunds.insert(
      0,
      PanelRefund(
        booking,
        reason: reason,
        amount: refund,
        cancelledAt: now(),
        due: addWorkdays(now(), 7),
        status: RefundStatus.needsAccount,
      ),
    );
  });

  /// Studio baru muncul di daftar, tapi belum tampil di aplikasi sampai
  /// pemiliknya melengkapi ruangan dan foto.
  /// Isian mitra langsung dipakai. Kalau sudah lengkap, studionya tampil.
  void approve(StudioApplication a) =>
      act('Menyetujui studio ${a.name}', 'Studio', () {
        a
          ..status = ApplicationStatus.approved
          ..reviewedAt = now();
        final studio =
            PanelStudio(
                Studio(
                  name: a.name,
                  room: '${a.rooms.firstOrNull?.type ?? 'Regular'} Room',
                  area: a.area,
                  city: areas.containsKey(a.area) ? a.area : 'Jakarta Barat',
                  distanceKm: 0,
                  pricePerHour: a.lowestPrice,
                  rating: 0,
                  photo: a.photos.firstOrNull ?? samplePhotos.first,
                  address: a.address,
                  categories: a.categories,
                ),
                partner: 'Kelola sendiri',
                manager: a.manager,
                rooms: a.rooms,
                account: a.bank.valid
                    ? PartnerAccount(a.bank.masked, holder: a.bank.owner)
                    : PartnerAccount('Belum diisi'),
                published: false,
              )
              ..about = a.about
              ..photos = a.photos
              ..whatsapp = a.whatsapp
              ..facilities = a.facilities;
        if (a.hoursRange case final range?) {
          studio.hours = {for (final day in studio.hours.keys) day: range};
        }
        studio.published = studio.missing.isEmpty;
        studios.add(studio);
      });

  /// Rekening yang cocok juga melepas pencairan yang ditahan.
  void approveAccount(PanelStudio studio) =>
      act('Menyetujui rekening ${studio.name}', 'Studio', () {
        studio.account.status = AccountStatus.ok;
        for (final payout in payouts.where((p) => p.studio == studio.name)) {
          payout
            ..held = false
            ..bank = studio.account.label;
        }
      });

  /// Tindakan terbaru dulu.
  final log = sampleLog();

  /// Mengubah data lalu memperbarui semua halaman yang memakainya.
  void change(VoidCallback update) {
    update();
    notifyListeners();
  }

  /// Seperti [change], tapi tindakan tim Senada dicatat di Log Aktivitas.
  void act(String text, String about, [VoidCallback? update]) => change(() {
    update?.call();
    final account = _account!;
    if (account.role.team) {
      log.insert(0, LogEntry(now(), account.name, text, about));
    }
  });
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

/// Syarat kata sandi baru, `null` kalau sudah benar.
String? passwordProblem(String password, String repeated) {
  if (password.length < 10 ||
      !password.contains(RegExp('[A-Za-z]')) ||
      !password.contains(RegExp('[0-9]'))) {
    return 'Minimal 10 karakter, pakai huruf dan angka.';
  }
  return password == repeated ? null : 'Kata sandinya belum sama.';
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
