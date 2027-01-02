import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/dates.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/device.dart';
import '../../widgets/overlays.dart';
import '../../widgets/photo.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_content.dart';
import '../data/panel_partners.dart';
import '../widgets/booking_parts.dart';
import '../widgets/members.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

enum StudioTab { all, applications, off }

class PhotoRow extends StatelessWidget {
  const PhotoRow(this.photos, {super.key, this.size = const Size(150, 104)});

  final List<String> photos;
  final Size size;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpace.md,
    runSpacing: AppSpace.md,
    children: [
      for (final photo in photos)
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.tag),
          child: Photo(photo, width: size.width, height: size.height),
        ),
    ],
  );
}

class StudioStatus extends StatelessWidget {
  const StudioStatus(this.studio, {super.key});

  final PanelStudio studio;

  @override
  Widget build(BuildContext context) => studio.offReason != null
      ? const StatusDot('Nonaktif', StatusKind.failed)
      : studio.published
      ? const StatusDot('Aktif', StatusKind.success)
      : const StatusDot('Belum tampil', StatusKind.neutral);
}

class StudiosPage extends StatefulWidget {
  const StudiosPage({super.key, this.tab = StudioTab.all});

  final StudioTab tab;

  @override
  State<StudiosPage> createState() => _StudiosPageState();
}

class _StudiosPageState extends State<StudiosPage> {
  static const _allCategories = 'Semua kategori';
  static const _allAreas = 'Semua area';

  late StudioTab _tab = widget.tab;
  String _query = '';
  String _area = _allAreas;
  String _category = _allCategories;
  String? _selected;

  Future<void> _invite() async {
    final admin = context.admin;
    var name = '';
    var email = '';
    final sent = await showPanelDialog(
      context,
      title: 'Undang studio',
      text:
          'Kami kirim tautan buat bikin kata sandi ke emailnya. Setelah masuk '
          'ke panel, pengelola mengisi pendaftaran studionya.',
      confirm: 'Kirim Undangan',
      canConfirm: () => name.trim().isNotEmpty && isEmail(email),
      children: (_, update) => [
        PanelField(
          'Nama studio',
          hint: 'Nama studionya',
          maxLength: 100,
          onChanged: (text) {
            name = text;
            update();
          },
        ),
        PanelField(
          'Email pengelola',
          hint: 'nama@email.example',
          onChanged: (text) {
            email = text;
            update();
          },
        ),
      ],
    );
    if (!sent || !mounted) return;
    final invited = await context.attempt(() async {
      await admin.act(
        'POST',
        '/undang-studio',
        const {'pendaftaran'},
        {'nama': name.trim(), 'email': email.trim()},
      );
      await admin.login.sendPasswordReset(email.trim());
    });
    if (invited && mounted) context.toast('Undangan terkirim');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final studios = admin.studios;
    final applications = admin.applications.where((a) => a.waiting).toList();
    final shown = [
      for (final s in studios)
        if ((_tab == StudioTab.all || s.offReason != null) &&
            (_area == _allAreas || s.area == _area) &&
            (_category == _allCategories || s.categories.contains(_category)) &&
            '${s.name} ${s.manager}'.toLowerCase().contains(
              _query.trim().toLowerCase(),
            ))
          s,
    ];
    return PanelScaffold(
      title: 'Studio',
      area: PanelArea.studios,
      children: [
        ToolRow(
          start: [
            FilterTabs(
              {
                StudioTab.all: 'Semua (${studios.length})',
                StudioTab.applications: 'Pengajuan (${applications.length})',
                StudioTab.off: 'Nonaktif',
              },
              selected: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
          ],
          end: [
            PanelButton(
              'Undang Studio',
              onPressed: context.ifCanEdit(PanelArea.studios, _invite),
            ),
          ],
        ),
        if (_tab == StudioTab.applications)
          ..._applications(applications)
        else ...[
          ToolRow(
            start: [
              PanelSearch(
                hint: 'Nama studio atau pengelola',
                onChanged: (text) => setState(() => _query = text),
              ),
              PanelDropdown(
                [
                  _allAreas,
                  ...{for (final s in studios) s.area},
                ],
                selected: _area,
                onSelected: (value) => setState(() => _area = value),
              ),
              PanelDropdown(
                [_allCategories, ...admin.options(OptionKind.categories)],
                selected: _category,
                onSelected: (value) => setState(() => _category = value),
              ),
            ],
          ),
          if (shown.isEmpty)
            const EmptyPanel(
              icon: 'building',
              title: 'Nggak ada studio di sini',
              text: 'Coba ganti filternya.',
            )
          else
            PanelTable(
              columns: const [
                PanelColumn('Studio'),
                PanelColumn('Area', width: 120),
                PanelColumn('Room', width: 50, end: true),
                PanelColumn('Rating', width: 90),
                PanelColumn('Harga mulai / jam', width: 130, end: true),
                PanelColumn('Status', width: 110),
              ],
              rows: [
                for (final s in shown)
                  PanelRow([
                    TwoLines(s.name, s.manager),
                    s.area,
                    '${s.rooms.length}',
                    s.ratingLabel,
                    s.lowestPrice == null ? '—' : rupiah(s.lowestPrice!),
                    StudioStatus(s),
                  ], onTap: () => context.open('/studio/${s.id}')),
              ],
              footer: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.screen,
                  vertical: AppSpace.md,
                ),
                child: PanelCaption(
                  '${shown.length} studio di '
                  '${shown.map((s) => s.area).toSet().length} area',
                ),
              ),
            ),
        ],
      ],
    );
  }

  List<Widget> _applications(List<StudioApplication> applications) {
    if (applications.isEmpty) {
      return const [
        EmptyPanel(
          icon: 'building',
          title: 'Nggak ada pengajuan baru',
          text: 'Studio yang mendaftar lewat undangan muncul di sini.',
        ),
      ];
    }
    final selected =
        applications.where((a) => a.id == _selected).firstOrNull ??
        applications.first;
    return [
      TwoColumns(
        sideFirst: true,
        sideWidth: 280,
        side: [
          Column(
            spacing: AppSpace.sm,
            children: [
              for (final a in applications)
                _ApplicationTile(
                  a,
                  selected: a == selected,
                  onTap: () => setState(() => _selected = a.id),
                ),
            ],
          ),
        ],
        main: [_ApplicationCard(selected, key: ValueKey(selected.id))],
      ),
    ];
  }
}

class _ApplicationTile extends StatelessWidget {
  const _ApplicationTile(
    this.application, {
    required this.selected,
    required this.onTap,
  });

  final StudioApplication application;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.accentSubtle : colors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Row(
              spacing: AppSpace.sm,
              children: [
                Expanded(
                  child: TwoLines(
                    application.name,
                    '${application.area} · masuk '
                    '${application.submittedAt!.dateLabel}',
                  ),
                ),
                AppIcon('chevron_right', color: colors.textSecondary, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard(this.application, {super.key});

  final StudioApplication application;

  Future<void> _decide(
    BuildContext context,
    String action,
    String? done, [
    Map<String, Object> body = const {},
  ]) async {
    final admin = context.admin;
    final saved = await context.attempt(
      () => admin.act(
        'POST',
        '/pendaftaran/${application.id}',
        const {'pendaftaran', 'studios'},
        {'aksi': action, ...body},
      ),
    );
    if (saved && done != null && context.mounted) context.toast(done);
  }

  Future<void> _reject(BuildContext context) async {
    var reason = '';
    final confirmed = await showPanelDialog(
      context,
      title: 'Tolak ${application.name}?',
      text: 'Pengelola dapat email berisi alasannya dan boleh mengajukan lagi.',
      confirm: 'Tolak Pengajuan',
      canConfirm: () => reason.trim().isNotEmpty,
      children: (_, update) => [
        PanelField(
          'Alasan',
          hint: 'Tulis alasannya',
          lines: 3,
          onChanged: (text) {
            reason = text;
            update();
          },
        ),
      ],
    );
    if (!confirmed || !context.mounted) return;
    await _decide(context, 'tolak', 'Pengajuan ditolak', {
      'pesan': reason.trim(),
    });
  }

  Future<void> _askFix(BuildContext context) async {
    final chosen = <String>{};
    var message = '';
    final confirmed = await showPanelDialog(
      context,
      title: 'Minta perbaikan',
      text: 'Pengajuan tetap di daftar sampai pengelola mengirim ulang.',
      confirm: 'Kirim',
      canConfirm: () => chosen.isNotEmpty && message.trim().isNotEmpty,
      children: (_, update) => [
        for (final fix in StudioApplication.fixSteps.keys)
          CheckRow(
            fix,
            value: chosen.contains(fix),
            onChanged: (value) {
              value ? chosen.add(fix) : chosen.remove(fix);
              update();
            },
          ),
        PanelField(
          'Pesan untuk pengelola',
          hint: 'Jelaskan apa yang perlu diperbaiki',
          lines: 3,
          onChanged: (text) {
            message = text;
            update();
          },
        ),
      ],
    );
    if (!confirmed || !context.mounted) return;
    await _decide(context, 'perbaiki', 'Permintaan perbaikan terkirim', {
      'pesan': message.trim(),
      'perbaikan': [...chosen],
    });
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final a = application;
    final days = admin
        .now()
        .dateOnly
        .difference(a.submittedAt!.dateOnly)
        .inDays;
    final ready = a.checked.length == StudioApplication.checks.length;
    final reviewing = a.status == ApplicationStatus.review;
    VoidCallback? edit(VoidCallback action) =>
        reviewing ? context.ifCanEdit(PanelArea.studios, action) : null;
    Widget column(List<(String, String)> rows) => Expanded(
      child: Column(
        spacing: AppSpace.md,
        children: [for (final (label, value) in rows) InfoRow(label, value)],
      ),
    );
    return PanelCard(
      title: a.name,
      text: 'Diajukan ${a.submittedAt!.dateLabel}, ${a.submittedAt!.timeLabel}',
      trailing: a.status == ApplicationStatus.needsFix
          ? const StatusDot('Menunggu perbaikan', StatusKind.waiting)
          : StatusDot(
              days == 0 ? 'Masuk hari ini' : 'Menunggu $days hari',
              StatusKind.waiting,
            ),
      children: [
        PhotoRow(a.photos),
        if (a.idPhoto case final photo?)
          Row(
            spacing: AppSpace.lg,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.tag),
                child: IdPhoto(photo, width: 240, height: 152),
              ),
              Expanded(
                child: TwoLines(
                  'KTP pengelola',
                  'Cocokkan dengan nama ${a.manager}',
                ),
              ),
            ],
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.xxl,
          children: [
            column([
              ('Pengelola', a.manager),
              ('Email', a.email),
              ('WhatsApp', a.whatsapp),
              ('Alamat', '${a.address}, ${a.area}, ${a.city}'),
              ('Titik peta', a.location.isEmpty ? 'Belum diisi' : a.location),
              ('Room', a.roomSummary),
              ('Harga mulai', '${rupiah(a.lowestPrice)} / jam'),
            ]),
            column([
              ('Kategori', a.categories.join(', ')),
              ('Jam buka', a.hours),
              ('Fasilitas', a.facilities.join(', ')),
              ('Rekening', '${a.bank.bank} ${a.bank.number}'),
              ('Nama di rekening', a.bank.owner),
            ]),
          ],
        ),
        const Divider(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            Text(
              'Pemeriksaan',
              style: AppText.label.copyWith(color: context.colors.textPrimary),
            ),
            for (final check in StudioApplication.checks)
              CheckRow(
                check,
                text:
                    check == StudioApplication.photoCheck &&
                        a.photos.length < StudioApplication.minPhotos
                    ? 'Baru ada ${a.photos.length} foto'
                    : null,
                value: a.checked.contains(check),
                onChanged:
                    reviewing &&
                        admin.access(PanelArea.studios) == PanelAccess.edit
                    ? (value) => _decide(context, 'cek', null, {
                        'dicek': [
                          for (final other in StudioApplication.checks)
                            if (other == check
                                ? value
                                : a.checked.contains(other))
                              other,
                        ],
                      })
                    : null,
              ),
          ],
        ),
        ToolRow(
          start: [
            PanelButton(
              'Tolak',
              style: AppButtonStyle.text,
              onPressed: edit(() => _reject(context)),
            ),
            PanelButton(
              'Minta Perbaikan',
              style: AppButtonStyle.text,
              onPressed: edit(() => _askFix(context)),
            ),
          ],
          end: [
            PanelButton(
              'Setujui Studio',
              onPressed: ready
                  ? edit(
                      () => _decide(
                        context,
                        'setujui',
                        'Studio disetujui dan langsung tampil di aplikasi',
                      ),
                    )
                  : null,
            ),
          ],
        ),
        if (!reviewing)
          const PanelCaption(
            'Menunggu pengelola mengirim ulang.',
            align: TextAlign.end,
          )
        else if (!ready)
          const PanelCaption(
            'Studio bisa disetujui setelah semua pemeriksaan dicentang.',
            align: TextAlign.end,
          ),
      ],
    );
  }
}

/// Menonaktifkan karena [reason], atau mengaktifkan lagi kalau kosong.
Future<void> _setActive(
  BuildContext context,
  PanelStudio studio,
  String done, [
  String? reason,
]) async {
  final admin = context.admin;
  final saved = await context.attempt(
    () => admin.act(
      'POST',
      '/studios/${studio.id}/aktif',
      const {'studios'},
      {'aktif': reason == null, 'alasan': ?reason},
    ),
  );
  if (saved && context.mounted) context.toast(done);
}

/// Alasan menonaktifkan, dipakai tim Senada.
Future<void> deactivateStudio(BuildContext context, PanelStudio studio) async {
  var reason = '';
  final confirmed = await showPanelDialog(
    context,
    title: 'Nonaktifkan studio ini?',
    text:
        'Studio hilang dari pencarian dan nggak bisa dipesan. Booking yang '
        'sudah dibayar tetap jalan.',
    confirm: 'Nonaktifkan',
    canConfirm: () => reason.trim().isNotEmpty,
    children: (_, update) => [
      PanelText(studio.name, strong: true),
      PanelField(
        'Alasan',
        hint: 'Contoh: Renovasi gedung sampai 15 Jan 2027',
        lines: 3,
        onChanged: (text) {
          reason = text;
          update();
        },
      ),
    ],
  );
  if (!confirmed || !context.mounted) return;
  await _setActive(context, studio, 'Studio dinonaktifkan', reason.trim());
}

Future<void> activateStudio(BuildContext context, PanelStudio studio) async {
  final confirmed = await showPanelDialog(
    context,
    title: 'Aktifkan studio ini lagi?',
    text: 'Studio langsung muncul di pencarian dan bisa dipesan.',
    confirm: 'Aktifkan',
    width: 460,
    children: (_, _) => [PanelText(studio.name, strong: true)],
  );
  if (!confirmed || !context.mounted) return;
  await _setActive(context, studio, 'Studio aktif lagi dan tampil di aplikasi');
}

class StudioDetailPage extends StatelessWidget {
  const StudioDetailPage(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final studio = admin.studioOf(id);
    if (studio == null) {
      return PanelScaffold(
        title: 'Studio nggak ketemu',
        back: true,
        children: [
          EmptyPanel(
            icon: 'building',
            title: 'Studio nggak ketemu',
            text: 'Cari lagi dari daftar studio.',
            actions: [
              PanelButton(
                'Ke Daftar Studio',
                onPressed: () => context.goTo('/studio'),
              ),
            ],
          ),
        ],
      );
    }
    final upcoming = [
      for (final b in admin.bookings)
        if (b.studioId == studio.id &&
            b.holdsSlot &&
            b.end.isAfter(admin.now()))
          b,
    ]..sort((a, b) => a.start.compareTo(b.start));
    final payout = admin.payouts
        .where((p) => p.studioId == studio.id)
        .firstOrNull;
    final check = admin.accountChecks
        .where((c) => c.studioId == studio.id)
        .firstOrNull;
    final phone = studio.whatsapp;
    final canEdit = admin.access(PanelArea.studios) == PanelAccess.edit;
    final canSeeMoney = admin.access(PanelArea.money) != PanelAccess.none;
    Widget titled(String title, Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [PanelHeading(title), child],
    );
    return PanelScaffold(
      title: studio.name,
      back: true,
      area: PanelArea.studios,
      children: [
        if (studio.offReason case final reason?)
          PanelAlert(
            'Studio ini lagi nonaktif',
            '$reason. Nggak muncul di pencarian dan nggak bisa dipesan.',
            action: PanelButton(
              'Aktifkan Lagi',
              onPressed: canEdit ? () => activateStudio(context, studio) : null,
            ),
          ),
        TwoColumns(
          main: [
            PanelCard(
              title: 'Profil di aplikasi',
              trailing: StudioStatus(studio),
              children: [
                if (studio.photos.isEmpty)
                  const PanelText('Belum ada foto.', muted: true)
                else
                  PhotoRow(
                    studio.photos.take(3).toList(),
                    size: const Size(180, 120),
                  ),
                if (studio.about.isNotEmpty) PanelText(studio.about),
                InfoRow('Alamat', studio.address),
                for (final MapEntry(key: group, value: days)
                    in dayGroups.entries)
                  InfoRow('Jam buka $days', studio.hoursLabel(group)),
                InfoRow('Rating', studio.ratingLabel),
              ],
            ),
            titled(
              'Room',
              studio.rooms.isEmpty
                  ? const PanelText('Belum ada room di sini', muted: true)
                  : PanelTable(
                      noun: 'room',
                      columns: const [
                        PanelColumn('Room'),
                        PanelColumn('Tipe', width: 110),
                        PanelColumn('Kapasitas', width: 110),
                        PanelColumn('Harga / jam', width: 110, end: true),
                        PanelColumn('Status', width: 110),
                      ],
                      rows: [
                        for (final room in studio.rooms)
                          PanelRow([
                            PanelText(room.name, strong: true),
                            room.type,
                            '${room.capacity} orang',
                            rupiah(room.price),
                            room.open
                                ? const StatusDot('Dibuka', StatusKind.success)
                                : const StatusDot(
                                    'Ditutup',
                                    StatusKind.neutral,
                                  ),
                          ]),
                      ],
                    ),
            ),
            titled(
              'Booking mendatang',
              upcoming.isEmpty
                  ? const PanelText('Belum ada booking di sini', muted: true)
                  : BookingTable(
                      upcoming,
                      columns: const [
                        BookingColumn.code,
                        BookingColumn.customer,
                        BookingColumn.room,
                        BookingColumn.schedule,
                        BookingColumn.status,
                      ],
                    ),
            ),
          ],
          side: [
            PanelCard(
              title: 'Pengelola',
              spacing: AppSpace.md,
              children: [
                InfoRow('Nama', studio.manager),
                InfoRow('WhatsApp', phone.isEmpty ? 'Belum diisi' : phone),
                PanelButton.outline(
                  'Hubungi Pengelola',
                  onPressed: phone.isEmpty
                      ? null
                      : () => launchUrl(
                          whatsappUri(phone),
                          mode: LaunchMode.externalApplication,
                        ),
                ),
              ],
            ),
            if (check != null) _AccountCard(check, studio.name),
            if (payout != null)
              PanelCard(
                title: 'Pencairan berikutnya',
                text: 'Sesi ${admin.payoutWeek}',
                spacing: AppSpace.md,
                children: [
                  InfoRow('Sesi', '${payout.sessions}'),
                  InfoRow('Sewa studio', rupiah(payout.gross)),
                  InfoRow('Komisi', '−${rupiah(payout.commission)}'),
                  InfoRow('Dibayar', rupiah(payout.net), strong: true),
                ],
              ),
            PanelCard(
              title: 'Tindakan',
              spacing: AppSpace.md,
              children: [
                if (canSeeMoney)
                  PanelButton.outline(
                    'Lihat Pencairan',
                    onPressed: () => context.goTo('/pencairan'),
                  ),
                studio.offReason == null
                    ? PanelButton.outline(
                        'Nonaktifkan Studio',
                        onPressed: canEdit
                            ? () => deactivateStudio(context, studio)
                            : null,
                      )
                    : PanelButton.outline(
                        'Aktifkan Lagi',
                        onPressed: canEdit
                            ? () => activateStudio(context, studio)
                            : null,
                      ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard(this.check, this.studio);

  final AccountCheck check;
  final String studio;

  Future<void> _decide(
    BuildContext context,
    String done, [
    String? reason,
  ]) async {
    final admin = context.admin;
    final saved = await context.attempt(
      () => admin.act(
        'POST',
        '/rekening/${check.studioId}',
        const {'rekening'},
        {
          'cocok': reason == null,
          // Supaya yang diganti studio barusan tidak ikut disetujui.
          'nomor': check.number,
          'alasan': ?reason,
        },
      ),
    );
    if (saved && context.mounted) context.toast(done);
  }

  Future<void> _reject(BuildContext context) async {
    const reasons = [
      'Nama pemilik nggak cocok',
      'Rekening tidak aktif',
      'Bukti kurang jelas',
    ];
    var reason = reasons.first;
    final confirmed = await showPanelDialog(
      context,
      title: 'Tolak rekening ini?',
      text:
          'Mitra dapat notifikasi dan diminta mengirim rekening lain. '
          'Pencairan tetap ditahan.',
      confirm: 'Tolak Rekening',
      children: (_, update) => [
        RadioRows(
          {for (final option in reasons) option: (option, null)},
          label: 'Alasan',
          selected: reason,
          onChanged: (value) {
            reason = value;
            update();
          },
        ),
      ],
    );
    if (!confirmed || !context.mounted) return;
    await _decide(context, 'Rekening ditolak, mitra sudah dikabari', reason);
  }

  @override
  Widget build(BuildContext context) => PanelCard(
    title: 'Periksa rekening',
    trailing: const StatusDot('Perlu dicek', StatusKind.failed),
    spacing: AppSpace.md,
    children: [
      PanelText(
        '$studio mengganti rekening pencairan ${check.sentAt.dateLabel}.',
      ),
      if (check.previous case final previous?)
        InfoRow('Rekening lama', previous),
      InfoRow('Rekening baru', '${check.bank} ${check.number}'),
      InfoRow('Nama di rekening', check.owner),
      InfoRow('Nama pengelola', check.manager),
      PanelButton(
        'Setujui Rekening',
        onPressed: context.ifCanEdit(
          PanelArea.money,
          () => _decide(context, 'Rekening disetujui, pencairan dilanjutkan'),
        ),
      ),
      PanelButton.outline(
        'Tolak',
        onPressed: context.ifCanEdit(PanelArea.money, () => _reject(context)),
      ),
    ],
  );
}
