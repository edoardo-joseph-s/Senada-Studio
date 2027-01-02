import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_content.dart';
import '../data/panel_partners.dart';
import '../pages/auth_page.dart' show AuthTitle;
import '../pages/banners_page.dart' show requiredError;
import '../pages/studios_page.dart' show PhotoRow;
import '../widgets/booking_parts.dart';
import '../widgets/members.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import 'income_page.dart' show AccountFields;
import 'rooms_page.dart' show ChipField, PhotoPicker, minPrice, uploadPhoto;

/// Kerangka halaman pendaftaran: satu kolom tanpa menu samping.
class PartnerShell extends StatelessWidget {
  const PartnerShell({
    super.key,
    this.actions = const [],
    required this.children,
  });

  final List<Widget> actions;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return Scaffold(
      body: Column(
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: EdgeInsets.symmetric(
              horizontal: wide ? AppSpace.xxl : AppSpace.lg,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: Row(
              spacing: AppSpace.md,
              children: [
                Expanded(
                  child: Row(
                    spacing: AppSpace.md,
                    children: [
                      const Flexible(child: SenadaLogo()),
                      if (wide)
                        const PanelText('Pendaftaran mitra', muted: true),
                    ],
                  ),
                ),
                ...actions,
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                40,
                AppSpace.lg,
                64,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.xl,
                    children: children,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const partnerWelcome = AuthTitle(
  'Daftarkan studiomu di Senada',
  'Isi data studio sekitar 10 menit. Tim Senada meninjaunya paling lama 2 '
      'hari kerja.',
);

class PreparationCard extends StatelessWidget {
  const PreparationCard({super.key});

  @override
  Widget build(BuildContext context) => PanelCard(
    title: 'Siapkan dulu',
    spacing: AppSpace.md,
    children: [
      for (final (icon, text) in const [
        ('image', 'Minimal 6 foto studio dan room'),
        ('profile', 'KTP pengelola'),
        ('wallet', 'Rekening atas nama pengelola atau usaha'),
      ])
        Row(
          spacing: AppSpace.md,
          children: [
            AppIcon(icon, color: context.colors.textSecondary, size: 20),
            Expanded(child: PanelText(text)),
          ],
        ),
    ],
  );
}

/// Pendaftaran studio oleh calon mitra, dari isian sampai hasilnya.
class PartnerPage extends StatefulWidget {
  const PartnerPage({super.key});

  @override
  State<PartnerPage> createState() => _PartnerPageState();
}

class _PartnerPageState extends State<PartnerPage> {
  static const _pickCity = 'Pilih kota';

  /// Langkah isian yang dibuka, `null` untuk halaman status.
  int? _step;
  bool _tried = false;
  bool _agreed = false;

  /// Isian yang sedang diubah. Diganti kalau statusnya berubah di server.
  StudioApplication? _draft;

  StudioApplication? _current(StudioApplication? saved) {
    if (saved?.id != _draft?.id || saved?.status != _draft?.status) {
      _draft = saved;
    }
    return _draft;
  }

  Future<bool> _save(StudioApplication a, {bool submit = false}) {
    final admin = context.admin;
    return context.attempt(() => admin.saveRegistration(a, submit: submit));
  }

  void _open(int? step, {bool tried = false}) => setState(() {
    _step = step;
    _tried = tried;
  });

  Future<void> _next(StudioApplication a, int step) async {
    if (a.editable) {
      if (!_complete(a, step)) return setState(() => _tried = true);
      if (!await _save(a) || !mounted) return;
    }
    _open(step + 1);
  }

  Future<void> _submit(StudioApplication a) async {
    for (var step = 0; step < 3; step++) {
      if (!_complete(a, step)) return _open(step, tried: true);
    }
    if (!await _save(a, submit: true) || !mounted) return;
    _open(null);
    context.toast('Pengajuan terkirim');
  }

  bool _complete(StudioApplication a, int step) => switch (step) {
    0 =>
      a.hoursRange != null &&
          a.categories.isNotEmpty &&
          [
            a.name,
            a.about,
            a.address,
            a.area,
            a.city,
            a.whatsapp,
          ].every((text) => text.trim().isNotEmpty) &&
          (a.location.trim().isEmpty || a.point != null),
    1 => a.rooms.isNotEmpty && a.photos.length >= StudioApplication.minPhotos,
    _ => a.manager.trim().isNotEmpty && a.idPhoto != null && a.bank.valid,
  };

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final a = _current(admin.registration);
    final hasPanel = admin.ownStudios.isNotEmpty;
    final waiting = admin.isLoading || admin.failure != null;
    final step = _step ?? (a?.status == ApplicationStatus.draft ? 0 : null);
    return PartnerShell(
      key: ValueKey(step),
      actions: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width >= 700 ? 280 : 90,
          ),
          child: Text(
            admin.account!.email,
            overflow: TextOverflow.ellipsis,
            style: AppText.table.copyWith(color: context.colors.textSecondary),
          ),
        ),
        if (hasPanel)
          PanelButton(
            'Ke Panel',
            style: AppButtonStyle.text,
            onPressed: () => context.goTo('/'),
          ),
        PanelButton(
          'Keluar',
          style: AppButtonStyle.text,
          onPressed: () => confirmSignOut(context),
        ),
      ],
      children: waiting
          ? [LoadState(admin.failure, onRetry: admin.touch)]
          : a == null
          ? [
              partnerWelcome,
              const PreparationCard(),
              Align(
                alignment: Alignment.centerRight,
                child: PanelButton(
                  'Mulai Isi Data',
                  onPressed: () => context.attempt(admin.startRegistration),
                ),
              ),
            ]
          : step == null
          ? _status(a)
          : _form(a, step),
    );
  }

  List<Widget> _form(StudioApplication a, int step) {
    final locked = a.status == ApplicationStatus.review;
    void edit(VoidCallback update) => setState(update);
    final fields = switch (step) {
      0 => _profile(a, edit),
      1 => _rooms(a, edit),
      _ => _identity(a, edit),
    };
    return [
      _Steps(step),
      switch (step) {
        0 => const AuthTitle(
          'Profil studio',
          'Ini yang dilihat penyewa di aplikasi.',
        ),
        1 => const AuthTitle(
          'Room dan foto',
          'Minimal 1 room dan 6 foto. Foto pertama jadi sampul.',
        ),
        _ => const AuthTitle(
          'Identitas dan rekening',
          'Cuma dipakai tim Senada buat pemeriksaan dan pencairan. Nggak '
              'tampil di aplikasi.',
        ),
      },
      if (locked)
        const PanelNote('Datanya nggak bisa diubah selama masih ditinjau.'),
      IgnorePointer(
        ignoring: locked,
        child: ExcludeFocus(
          excluding: locked,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.xl,
            children: fields,
          ),
        ),
      ),
      ToolRow(
        start: [
          if (!locked)
            PanelButton(
              'Simpan, Lanjut Nanti',
              style: AppButtonStyle.text,
              onPressed: () async {
                if (!await _save(a) || !mounted) return;
                context.toast('Draf disimpan, lanjutkan kapan saja');
                if (a.status != ApplicationStatus.draft) _open(null);
              },
            ),
        ],
        end: [
          if (step > 0 || a.status != ApplicationStatus.draft)
            PanelButton(
              'Kembali',
              style: AppButtonStyle.text,
              onPressed: () => _open(step == 0 ? null : step - 1),
            ),
          if (step < 2)
            PanelButton('Lanjut', onPressed: () => _next(a, step))
          else if (!locked)
            PanelButton(
              'Kirim Pengajuan',
              onPressed: _agreed ? () => _submit(a) : null,
            ),
        ],
      ),
    ];
  }

  List<Widget> _profile(StudioApplication a, void Function(VoidCallback) edit) {
    final admin = context.admin;
    return [
      PanelCard(
        children: [
          PanelField(
            'Nama studio',
            text: a.name,
            hint: 'Nama studionya',
            maxLength: 40,
            error: requiredError(_tried, a.name),
            onChanged: (text) => edit(() => a.name = text),
          ),
          PanelField(
            'Tentang studio',
            text: a.about,
            hint: 'Ceritakan singkat ruangan dan alatnya',
            lines: 3,
            error: requiredError(_tried, a.about),
            onChanged: (text) => edit(() => a.about = text),
          ),
          PanelField(
            'Alamat',
            text: a.address,
            hint: 'Alamat lengkap',
            error: requiredError(_tried, a.address),
            onChanged: (text) => edit(() => a.address = text),
          ),
          FieldPair(
            PanelField(
              'Area',
              text: a.area,
              hint: 'Contoh: Tebet',
              maxLength: 50,
              error: requiredError(_tried, a.area),
              onChanged: (text) => edit(() => a.area = text),
            ),
            PanelSelect(
              'Kota',
              {
                _pickCity,
                ...admin.options(OptionKind.areas),
                if (a.city.isNotEmpty) a.city,
              }.toList(),
              selected: a.city.isEmpty ? _pickCity : a.city,
              error: requiredError(_tried, a.city),
              onSelected: (city) =>
                  edit(() => a.city = city == _pickCity ? '' : city),
            ),
          ),
          PanelField(
            'Titik peta',
            text: a.location,
            hint: 'Contoh: -6.2264, 106.8536',
            help:
                'Boleh dikosongkan. Salin angkanya dari Google Maps supaya '
                'studiomu muncul di peta.',
            error: a.location.trim().isNotEmpty && a.point == null
                ? 'Tulis dua angka yang dipisah koma.'
                : null,
            onChanged: (text) => edit(() => a.location = text),
          ),
          FieldPair(
            PanelField(
              'WhatsApp studio',
              text: a.whatsapp,
              hint: '08xx',
              error: requiredError(_tried, a.whatsapp),
              onChanged: (text) => edit(() => a.whatsapp = text),
            ),
            PanelField(
              'Jam buka',
              text: a.hours,
              hint: 'Contoh: 10:00–22:00',
              error: _tried && a.hours.isNotEmpty && a.hoursRange == null
                  ? 'Tulis seperti 10:00–22:00.'
                  : requiredError(_tried, a.hours),
              onChanged: (text) => edit(() => a.hours = text),
            ),
          ),
          ChipField(
            'Kategori',
            {...admin.options(OptionKind.categories), ...a.categories},
            selected: a.categories,
            error: _tried && a.categories.isEmpty
                ? 'Pilih minimal satu.'
                : null,
            onChanged: () => edit(() {}),
          ),
          ChipField(
            'Fasilitas',
            {...admin.options(OptionKind.facilities), ...a.facilities},
            selected: a.facilities,
            onChanged: () => edit(() {}),
          ),
        ],
      ),
    ];
  }

  List<Widget> _rooms(StudioApplication a, void Function(VoidCallback) edit) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return [
      PanelCard(
        title: 'Room',
        trailing: PanelButton.outline(
          'Tambah Room',
          onPressed: () => _editRoom(a),
        ),
        children: [
          if (a.rooms.isEmpty)
            _tried
                ? const _Problem('Tambah minimal 1 room.')
                : const PanelText('Belum ada room di sini', muted: true),
          for (final room in a.rooms)
            Row(
              spacing: AppSpace.md,
              children: [
                if (a.photos.isNotEmpty)
                  PhotoRow([
                    a.photos[a.rooms.indexOf(room) % a.photos.length],
                  ], size: const Size(72, 56)),
                Expanded(
                  child: TwoLines(
                    room.name,
                    '${room.type} · ${room.capacity} orang'
                    '${wide ? '' : ' · ${rupiah(room.price)} / jam'}',
                  ),
                ),
                if (wide) PanelText('${rupiah(room.price)} / jam'),
                PanelButton(
                  'Ubah',
                  style: AppButtonStyle.text,
                  onPressed: () => _editRoom(a, room),
                ),
              ],
            ),
        ],
      ),
      PanelCard(
        title: 'Foto',
        text: a.photos.length < StudioApplication.minPhotos
            ? '${a.photos.length} dari minimal ${StudioApplication.minPhotos} '
                  'foto'
            : '${a.photos.length} foto',
        children: [
          PhotoPicker(a.photos, onChanged: () => edit(() {})),
          if (_tried && a.photos.length < StudioApplication.minPhotos)
            _Problem(
              'Kurang ${StudioApplication.minPhotos - a.photos.length} foto '
              'lagi.',
            ),
        ],
      ),
    ];
  }

  Future<void> _editRoom(StudioApplication a, [PanelRoom? room]) async {
    final types = context.admin.options(OptionKind.roomTypes);
    var name = room?.name ?? 'Room ${a.rooms.length + 1}';
    var type = room?.type ?? types.firstOrNull ?? '';
    var size = room?.size ?? '';
    var capacity = room?.capacity ?? 0;
    var price = room?.price ?? 0;
    var tried = false;
    var delete = false;
    String? nameProblem() =>
        a.rooms.any(
          (r) => r != room && r.name.toLowerCase() == name.trim().toLowerCase(),
        )
        ? 'Sudah ada room dengan nama ini.'
        : name.trim().isEmpty
        ? 'Wajib diisi.'
        : null;
    final saved = await showPanelDialog(
      context,
      title: 'Data room',
      confirm: 'Simpan',
      onConfirm: () {
        tried = true;
        return nameProblem() == null &&
            type.isNotEmpty &&
            size.trim().isNotEmpty &&
            capacity > 0 &&
            price >= minPrice;
      },
      children: (dialog, update) => [
        FieldPair(
          PanelField(
            'Nama room',
            text: name,
            hint: 'Contoh: Room 4',
            maxLength: 24,
            error: nameProblem(),
            onChanged: (text) {
              name = text;
              update();
            },
          ),
          PanelSelect(
            'Tipe',
            {type, ...types}.toList(),
            selected: type,
            onSelected: (value) {
              type = value;
              update();
            },
          ),
        ),
        FieldPair(
          PanelField(
            'Kapasitas',
            text: capacity == 0 ? '' : '$capacity',
            hint: 'Berapa orang',
            number: true,
            maxLength: 2,
            error: tried && capacity <= 0 ? 'Wajib diisi.' : null,
            onChanged: (text) {
              capacity = int.tryParse(text) ?? 0;
              update();
            },
          ),
          PanelField(
            'Harga per jam',
            text: price == 0 ? '' : '$price',
            hint: 'Contoh: 150000',
            help: price == 0 ? null : rupiah(price),
            number: true,
            maxLength: 7,
            error: tried && price < minPrice
                ? 'Minimal ${rupiah(minPrice)}.'
                : null,
            onChanged: (text) {
              price = int.tryParse(text) ?? 0;
              update();
            },
          ),
        ),
        PanelField(
          'Ukuran',
          text: size,
          hint: 'Contoh: 5 × 6 m',
          maxLength: 16,
          error: requiredError(tried, size),
          onChanged: (text) {
            size = text;
            update();
          },
        ),
        if (room != null)
          Align(
            alignment: Alignment.centerLeft,
            child: PanelLink(
              'Hapus room',
              onTap: () {
                delete = true;
                Navigator.pop(dialog);
              },
            ),
          ),
      ],
    );
    if (!mounted || !(saved || delete)) return;
    final item = PanelRoom(
      name.trim(),
      type,
      price,
      id: room?.id,
      capacity: capacity,
      size: size.trim(),
    );
    setState(() {
      if (room == null) {
        a.rooms.add(item);
      } else if (delete) {
        a.rooms.remove(room);
      } else {
        a.rooms[a.rooms.indexOf(room)] = item;
      }
    });
  }

  List<Widget> _identity(
    StudioApplication a,
    void Function(VoidCallback) edit,
  ) => [
    PanelCard(
      title: 'KTP pengelola',
      children: [
        PanelField(
          'Nama lengkap',
          text: a.manager,
          hint: 'Nama sesuai KTP',
          maxLength: 100,
          error: requiredError(_tried, a.manager),
          onChanged: (text) => edit(() => a.manager = text),
        ),
        Row(
          spacing: AppSpace.lg,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.tag),
              child: IdPhoto(a.idPhoto, width: 112, height: 72),
            ),
            Expanded(
              child: TwoLines(
                a.idPhoto == null ? 'Belum ada foto KTP' : 'Foto KTP terpasang',
                'Jelas dan nggak terpotong',
              ),
            ),
            PanelButton.outline(
              a.idPhoto == null ? 'Pilih Foto' : 'Ganti',
              onPressed: () async {
                final photo = await uploadPhoto(context);
                if (photo != null && mounted) edit(() => a.idPhoto = photo);
              },
            ),
          ],
        ),
        if (_tried && a.idPhoto == null)
          const _Problem('Foto KTP wajib diisi.'),
      ],
    ),
    PanelCard(
      title: 'Rekening pencairan',
      children: [
        AccountFields(
          a.bank,
          tried: _tried,
          paired: true,
          onChanged: () => edit(() {}),
        ),
      ],
    ),
    PanelCard(
      title: 'Yang dibayar ke kamu',
      spacing: AppSpace.md,
      children: [
        InfoRow('Komisi Senada', switch (context.admin.currentRules) {
          final rules? => '${rules.commission}% dari sewa',
          null => '…',
        }),
        const InfoRow('Pencairan', 'Setiap Senin'),
      ],
    ),
    if (a.editable)
      CheckRow(
        'Datanya benar dan aku setuju dengan aturan mitra Senada',
        value: _agreed,
        onChanged: (value) => setState(() => _agreed = value),
      ),
  ];

  List<Widget> _status(StudioApplication a) {
    final fixCount =
        const ['', 'satu', 'dua', 'tiga'].elementAtOrNull(a.fixes.length) ??
        '${a.fixes.length}';
    final (icon, title, text, label, kind) = switch (a.status) {
      // Yang disetujui langsung diganti panel studionya.
      ApplicationStatus.draft ||
      ApplicationStatus.review ||
      ApplicationStatus.approved => (
        'document',
        'Pengajuanmu lagi ditinjau',
        'Biasanya selesai dalam 2 hari kerja. Kami kabari lewat email begitu '
            'ada hasilnya.',
        'Sedang ditinjau',
        StatusKind.waiting,
      ),
      ApplicationStatus.rejected => (
        'close',
        'Pengajuanmu belum bisa disetujui',
        '${a.message}${a.message.endsWith('.') ? '' : '.'} Kamu boleh '
            'mengajukan lagi dengan data yang benar.',
        'Ditolak',
        StatusKind.failed,
      ),
      ApplicationStatus.needsFix => (
        'warning',
        'Ada yang perlu diperbaiki',
        'Perbaiki $fixCount hal di bawah, lalu kirim ulang. Data lain nggak '
            'perlu diisi lagi.',
        'Perlu perbaikan',
        StatusKind.failed,
      ),
    };
    final result = switch (a.status) {
      ApplicationStatus.rejected => (
        'Ditolak',
        'Alasannya juga dikirim ke email',
      ),
      ApplicationStatus.needsFix => (
        'Menunggu perbaikan darimu',
        '${a.fixes.length} hal belum selesai',
      ),
      _ => ('Hasil pengajuan', 'Dikirim ke email'),
    };
    final reviewed = a.status == ApplicationStatus.review ? null : a.reviewedAt;
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.screen,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: context.colors.accentSubtle,
            child: AppIcon(icon, color: context.colors.accentText),
          ),
          Expanded(child: AuthTitle(title, text)),
        ],
      ),
      if (a.status == ApplicationStatus.needsFix)
        PanelCard(
          title: 'Yang perlu diperbaiki',
          children: [
            PanelText(a.message),
            for (final fix in a.fixes)
              Row(
                spacing: AppSpace.md,
                children: [
                  Expanded(child: PanelText(fix, strong: true)),
                  PanelButton.outline(
                    'Perbaiki',
                    onPressed: () =>
                        _open(StudioApplication.fixSteps[fix], tried: true),
                  ),
                ],
              ),
          ],
        ),
      PanelCard(
        title: a.name,
        trailing: StatusDot(label, kind),
        spacing: AppSpace.md,
        children: [
          InfoRow('Pengelola', a.manager),
          InfoRow('Alamat', a.address),
          InfoRow('Room', a.roomSummary),
        ],
      ),
      PanelCard(
        title: 'Perjalanan pengajuan',
        children: [
          Timeline([
            (
              title: 'Data dikirim',
              text: switch (a.submittedAt) {
                final at? => '${at.dateLabel}, ${at.timeLabel}',
                null => '',
              },
              done: true,
            ),
            (
              title: 'Diperiksa tim Senada',
              text: reviewed == null
                  ? 'Identitas, alamat, foto, dan rekening'
                  : '${reviewed.dateLabel}, ${reviewed.timeLabel}',
              done: reviewed != null,
            ),
            (
              title: result.$1,
              text: result.$2,
              done: a.status == ApplicationStatus.approved,
            ),
          ]),
        ],
      ),
      ToolRow(
        end: [
          switch (a.status) {
            ApplicationStatus.rejected => PanelButton(
              'Ajukan Lagi',
              onPressed: () {
                final admin = context.admin;
                context.attempt(() => admin.startRegistration(a));
              },
            ),
            ApplicationStatus.needsFix => PanelButton(
              'Kirim Ulang',
              onPressed: () => _submit(a),
            ),
            _ => PanelButton.outline('Lihat Data', onPressed: () => _open(0)),
          },
        ],
      ),
    ];
  }
}

class _Problem extends StatelessWidget {
  const _Problem(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      text,
      style: AppText.caption.copyWith(color: context.colors.error),
    ),
  );
}

/// Tiga langkah isian dengan tanda untuk yang sudah selesai.
class _Steps extends StatelessWidget {
  const _Steps(this.current);

  final int current;

  static const _labels = [
    'Profil studio',
    'Room dan foto',
    'Identitas dan rekening',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    Widget step(int index, String label) => Container(
      color: colors.background,
      padding: EdgeInsets.only(
        left: index == 0 ? 0 : AppSpace.md,
        right: index == _labels.length - 1 ? 0 : AppSpace.md,
      ),
      child: Semantics(
        label:
            'Langkah ${index + 1}, $label'
            '${index < current
                ? ', selesai'
                : index == current
                ? ', sedang diisi'
                : ''}',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.sm,
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: index < current
                  ? colors.success
                  : index == current
                  ? colors.accent
                  : colors.surface,
              child: index < current
                  ? AppIcon('check', color: colors.background, size: 14)
                  : Text(
                      '${index + 1}',
                      style: AppText.caption.copyWith(
                        color: index == current
                            ? colors.background
                            : colors.textSecondary,
                      ),
                    ),
            ),
            if (wide || index == current)
              Flexible(
                child: PanelText(
                  label,
                  strong: index == current,
                  muted: index > current,
                ),
              ),
          ],
        ),
      ),
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(height: 1, color: colors.border),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final (index, label) in _labels.indexed)
              wide || index == current
                  ? Flexible(child: step(index, label))
                  : step(index, label),
          ],
        ),
      ],
    );
  }
}
