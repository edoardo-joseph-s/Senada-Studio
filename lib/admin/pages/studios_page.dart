import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_bookings.dart';
import '../data/panel_partners.dart';
import '../widgets/booking_parts.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

enum StudioTab { all, applications, off }

/// Foto contoh, dipakai bergiliran.
const samplePhotos = [
  'assets/images/home/akustika_space.png',
  'assets/images/home/gema_studio.jpg',
  'assets/images/home/irama_space.jpg',
  'assets/images/home/ruang_nada.jpg',
  'assets/images/home/melodi_hub.jpg',
];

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
          child: Image.asset(
            photo,
            width: size.width,
            height: size.height,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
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
  StudioApplication? _selected;

  Future<void> _invite() async {
    final admin = context.admin;
    var name = '';
    var email = '';
    final sent = await showPanelDialog(
      context,
      title: 'Undang studio',
      text:
          'Kami kirim tautan pendaftaran mitra lewat email. Tautan berlaku '
          '3 hari.',
      confirm: 'Kirim Undangan',
      canConfirm: () => name.trim().isNotEmpty && isEmail(email),
      children: (_, update) => [
        PanelField(
          'Nama studio',
          hint: 'Nama studionya',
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
    admin.act('Mengundang studio ${name.trim()}', 'Studio');
    context.toast('Undangan terkirim');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final studios = admin.studios;
    final applications = admin.applications.where((a) => a.waiting).toList();
    final shown = [
      for (final s in studios)
        if ((_tab == StudioTab.all || s.offReason != null) &&
            (_area == _allAreas || s.info.area == _area) &&
            (_category == _allCategories ||
                s.info.categories.contains(_category)) &&
            '${s.name} ${s.partner} ${s.manager}'.toLowerCase().contains(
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
                  ...{for (final s in studios) s.info.area},
                ],
                selected: _area,
                onSelected: (value) => setState(() => _area = value),
              ),
              PanelDropdown(
                const [
                  _allCategories,
                  'Rehearsal',
                  'Recording',
                  'Podcast',
                  'Mixing',
                ],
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
                    TwoLines(s.name, s.partner),
                    s.info.area,
                    '${s.rooms.length}',
                    s.ratingLabel,
                    s.lowestPrice == null ? '—' : rupiah(s.lowestPrice!),
                    StudioStatus(s),
                  ], onTap: () => context.open('/studio/${s.slug}')),
              ],
              footer: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.screen,
                  vertical: AppSpace.md,
                ),
                child: PanelCaption(
                  '${shown.length} studio di '
                  '${shown.map((s) => s.info.area).toSet().length} area',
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
    final selected = applications.contains(_selected)
        ? _selected!
        : applications.first;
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
                  onTap: () => setState(() => _selected = a),
                ),
            ],
          ),
        ],
        main: [_ApplicationCard(selected, key: ValueKey(selected))],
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
                    '${application.submittedAt.dateLabel}',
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

  Future<void> _reject(BuildContext context) async {
    final admin = context.admin;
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
    admin.act('Menolak pengajuan ${application.name}', 'Studio', () {
      application
        ..status = ApplicationStatus.rejected
        ..message = reason.trim();
    });
    context.toast('Pengajuan ditolak');
  }

  Future<void> _askFix(BuildContext context) async {
    final admin = context.admin;
    const fixes = [
      'Tambah 2 foto room',
      'Verifikasi rekening',
      'Perbarui alamat',
    ];
    final chosen = <String>{};
    var message = '';
    final confirmed = await showPanelDialog(
      context,
      title: 'Minta perbaikan',
      text: 'Pengajuan tetap di antrean sampai pengelola mengirim ulang.',
      confirm: 'Kirim',
      canConfirm: () => chosen.isNotEmpty && message.trim().isNotEmpty,
      children: (_, update) => [
        for (final fix in fixes)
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
    admin.act('Meminta perbaikan ${application.name}', 'Studio', () {
      application
        ..status = ApplicationStatus.needsFix
        ..fixes = chosen.toList()
        ..message = message.trim();
    });
    context.toast('Permintaan perbaikan terkirim');
  }

  void _approve(BuildContext context) {
    context.admin.approve(application);
    context.toast('Studio disetujui, pemilik tinggal melengkapi datanya');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final a = application;
    final days = admin.now().dateOnly.difference(a.submittedAt.dateOnly).inDays;
    final ready = a.checked.length == StudioApplication.checks.length;
    VoidCallback? edit(VoidCallback action) =>
        context.ifCanEdit(PanelArea.studios, action);
    Widget column(List<(String, String)> rows) => Expanded(
      child: Column(
        spacing: AppSpace.md,
        children: [for (final (label, value) in rows) InfoRow(label, value)],
      ),
    );
    return PanelCard(
      title: a.name,
      text: 'Diajukan ${a.submittedAt.dateLabel}, ${a.submittedAt.timeLabel}',
      trailing: a.status == ApplicationStatus.needsFix
          ? const StatusDot('Menunggu perbaikan', StatusKind.waiting)
          : StatusDot(
              days == 0 ? 'Masuk hari ini' : 'Menunggu $days hari',
              StatusKind.waiting,
            ),
      children: [
        PhotoRow(samplePhotos.take(a.photos).toList()),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.xxl,
          children: [
            column([
              ('Pengelola', a.manager),
              ('Alamat', a.address),
              ('Room', a.rooms),
              ('Harga mulai', '${rupiah(a.pricePerHour)} / jam'),
            ]),
            column([
              ('Kategori', a.categories.join(', ')),
              ('Jam buka', '10:00–22:00'),
              ('Fasilitas', 'AC, Wi-Fi'),
              (
                'Rekening',
                a.checked.contains(StudioApplication.accountCheck)
                    ? 'Cocok'
                    : 'Belum diverifikasi',
              ),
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
                text: check == StudioApplication.photoCheck && a.photos < 6
                    ? 'Baru ada ${a.photos} foto'
                    : null,
                value: a.checked.contains(check),
                onChanged: admin.access(PanelArea.studios) == PanelAccess.edit
                    ? (value) => admin.change(
                        () => value
                            ? a.checked.add(check)
                            : a.checked.remove(check),
                      )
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
              onPressed: ready ? edit(() => _approve(context)) : null,
            ),
          ],
        ),
        if (!ready)
          const PanelCaption(
            'Studio bisa disetujui setelah semua pemeriksaan dicentang.',
            align: TextAlign.end,
          ),
      ],
    );
  }
}

/// Alasan menonaktifkan, dipakai tim Senada.
Future<void> deactivateStudio(BuildContext context, PanelStudio studio) async {
  final admin = context.admin;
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
  admin.act(
    'Menonaktifkan studio ${studio.name}',
    'Studio',
    () => studio.offReason = reason.trim(),
  );
  context.toast('Studio dinonaktifkan');
}

Future<void> activateStudio(BuildContext context, PanelStudio studio) async {
  final admin = context.admin;
  final confirmed = await showPanelDialog(
    context,
    title: 'Aktifkan studio ini lagi?',
    text: 'Studio langsung muncul di pencarian dan bisa dipesan.',
    confirm: 'Aktifkan',
    width: 460,
    children: (_, _) => [PanelText(studio.name, strong: true)],
  );
  if (!confirmed || !context.mounted) return;
  admin.act(
    'Mengaktifkan studio ${studio.name}',
    'Studio',
    () => studio.offReason = null,
  );
  context.toast('Studio aktif lagi dan tampil di aplikasi');
}

class StudioDetailPage extends StatelessWidget {
  const StudioDetailPage(this.slug, {super.key});

  final String slug;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final studio = admin.studios.where((s) => s.slug == slug).firstOrNull;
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
    final info = studio.info;
    final upcoming = [
      for (final b in admin.bookings)
        if (b.studio.panelName == studio.name &&
            b.status.holdsSlot &&
            b.end.isAfter(admin.now()))
          b,
    ]..sort((a, b) => a.start.compareTo(b.start));
    final payout = admin.payouts
        .where((p) => p.studio == studio.name)
        .firstOrNull;
    final canEdit = admin.access(PanelArea.studios) == PanelAccess.edit;
    final canSeeMoney = admin.access(PanelArea.money) != PanelAccess.none;
    final photo = samplePhotos.indexOf(info.photo);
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
          )
        else if (!studio.published)
          const PanelAlert(
            'Sudah disetujui, belum tampil di aplikasi',
            'Pemilik masih melengkapi room dan foto.',
          ),
        TwoColumns(
          main: [
            PanelCard(
              title: 'Profil di aplikasi',
              trailing: StudioStatus(studio),
              children: [
                PhotoRow([
                  for (var i = 0; i < 3; i++)
                    samplePhotos[(photo + i) % samplePhotos.length],
                ], size: const Size(180, 120)),
                const PanelText(
                  'Ruangan 5 × 4 m ber-AC. Sudah ada drum set, 2 speaker, mic '
                  'vokal, dan gitar listrik. Cocok buat latihan band, rekaman '
                  'vokal, atau live session.',
                ),
                InfoRow('Alamat', info.address),
                const InfoRow('Jam buka', '10:00–22:00'),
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
                InfoRow('Perusahaan', studio.partner),
                InfoRow('Kontak', studio.manager),
                const InfoRow('WhatsApp', '0812-xxxx-xxxx'),
                PanelButton.outline(
                  'Hubungi Pengelola',
                  onPressed: () => context.toast('Membuka WhatsApp'),
                ),
              ],
            ),
            if (canSeeMoney || canEdit) _AccountCard(studio),
            if (payout != null)
              PanelCard(
                title: 'Minggu ini',
                text: '21–27 Des 2026',
                spacing: AppSpace.md,
                children: [
                  InfoRow('Sesi', '${payout.sessions}'),
                  InfoRow('Sewa studio', rupiah(payout.gross)),
                  const InfoRow('Dibatalkan studio', '0'),
                  InfoRow('Komisi', '${admin.commissionPercent}%'),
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
  const _AccountCard(this.studio);

  final PanelStudio studio;

  Future<void> _reject(BuildContext context) async {
    final admin = context.admin;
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
    admin.act(
      'Menolak rekening ${studio.name}: $reason',
      'Studio',
      () => studio.account.status = AccountStatus.rejected,
    );
    context.toast('Rekening ditolak, mitra sudah dikabari');
  }

  void _approve(BuildContext context) {
    context.admin.approveAccount(studio);
    context.toast('Rekening disetujui, pencairan dilanjutkan');
  }

  @override
  Widget build(BuildContext context) {
    final account = studio.account;
    if (account.previous == null) {
      return PanelCard(
        title: 'Rekening pencairan',
        spacing: AppSpace.md,
        children: [
          InfoRow('Bank', account.label),
          const InfoRow('Status', 'Terverifikasi'),
        ],
      );
    }
    final (label, kind) = switch (account.status) {
      AccountStatus.ok => ('Cocok', StatusKind.success),
      AccountStatus.checking => ('Perlu dicek', StatusKind.failed),
      AccountStatus.rejected => ('Ditolak', StatusKind.neutral),
    };
    return PanelCard(
      title: 'Periksa rekening',
      trailing: StatusDot(label, kind),
      spacing: AppSpace.md,
      children: [
        PanelText('${studio.name} mengganti rekening pencairan 26 Des 2026.'),
        InfoRow('Rekening lama', account.previous!),
        InfoRow('Rekening baru', account.label),
        InfoRow('Nama di rekening', account.holder),
        InfoRow('Nama pengelola', studio.manager),
        switch (account.status) {
          AccountStatus.ok => const PanelNote(
            'Rekening baru dipakai mulai pencairan 28 Des 2026.',
          ),
          AccountStatus.rejected => const PanelNote(
            'Mitra diminta mengirim rekening lain. Pencairan masih ditahan.',
          ),
          AccountStatus.checking => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [
              PanelButton(
                'Setujui Rekening',
                onPressed: context.ifCanEdit(
                  PanelArea.money,
                  () => _approve(context),
                ),
              ),
              PanelButton.outline(
                'Tolak',
                onPressed: context.ifCanEdit(
                  PanelArea.money,
                  () => _reject(context),
                ),
              ),
            ],
          ),
        },
      ],
    );
  }
}
