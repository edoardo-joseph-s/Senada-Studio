import 'package:material_ui/material_ui.dart';

import '../../models/order.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/overlays.dart';
import '../../widgets/switch_row.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_bookings.dart';
import '../data/panel_partners.dart';
import '../data/panel_support.dart';
import '../pages/banners_page.dart' show requiredError;
import '../pages/studios_page.dart' show PhotoRow;
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

const minPhotos = StudioApplication.minPhotos;

/// Pilihan yang bisa lebih dari satu, mis. fasilitas.
class ChipField extends StatelessWidget {
  const ChipField(
    this.label,
    this.options, {
    super.key,
    required this.selected,
    required this.onChanged,
    this.error,
  });

  final String label;
  final String? error;
  final Iterable<String> options;
  final Set<String> selected;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.sm,
    children: [
      Text(
        label,
        style: AppText.label.copyWith(color: context.colors.textPrimary),
      ),
      Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        children: [
          for (final option in options)
            AppChip(
              label: option,
              selected: selected.contains(option),
              onTap: () {
                if (!selected.remove(option)) selected.add(option);
                onChanged();
              },
            ),
        ],
      ),
      if (error != null)
        Text(
          error!,
          style: AppText.caption.copyWith(color: context.colors.error),
        ),
    ],
  );
}

/// Foto yang bisa dihapus atau dijadikan sampul, dan kotak tambah foto.
/// shortcut: fotonya diambil dari contoh, belum dari komputer. Pakai pemilih
/// berkas setelah ada tempat menyimpan foto.
class PhotoPicker extends StatelessWidget {
  const PhotoPicker(this.photos, {super.key, required this.onChanged});

  final List<String> photos;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        Wrap(
          spacing: AppSpace.md,
          runSpacing: AppSpace.md,
          children: [
            for (final (index, photo) in photos.indexed)
              Stack(
                children: [
                  Tooltip(
                    message: index == 0 ? 'Sampul' : 'Jadikan sampul',
                    child: Semantics(
                      button: true,
                      child: GestureDetector(
                        onTap: () {
                          photos.insert(0, photos.removeAt(index));
                          onChanged();
                        },
                        child: PhotoRow([photo], size: const Size(148, 100)),
                      ),
                    ),
                  ),
                  Positioned(
                    top: AppSpace.xs,
                    right: AppSpace.xs,
                    child: IconButton(
                      tooltip: 'Hapus foto ${index + 1}',
                      onPressed: () {
                        photos.removeAt(index);
                        onChanged();
                      },
                      style: IconButton.styleFrom(
                        fixedSize: const Size.square(32),
                        backgroundColor: colors.background,
                      ),
                      icon: AppIcon(
                        'close',
                        color: colors.textPrimary,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
        Material(
          color: colors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.field),
            side: BorderSide(color: colors.borderStrong),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              photos.add(samplePhotos[photos.length % samplePhotos.length]);
              onChanged();
              context.toast('Foto terpasang');
            },
            child: const Padding(
              padding: EdgeInsets.all(AppSpace.xl),
              child: Column(
                spacing: AppSpace.xs,
                children: [
                  PanelText('Tambah foto', strong: true),
                  PanelCaption(
                    'JPG atau PNG, lebar minimal 1200 px, maksimal 5 MB',
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Menutup room meminta konfirmasi, membukanya langsung.
Future<void> setRoomOpen(
  BuildContext context,
  PanelRoom room, {
  required bool open,
}) async {
  final admin = context.admin;
  final upcoming = admin.upcomingIn(room).length;
  if (!open) {
    final confirmed = await showPanelDialog(
      context,
      title: 'Tutup room ini sementara?',
      text:
          'Room hilang dari pilihan di aplikasi.'
          '${upcoming == 0 ? '' : ' Ada $upcoming booking mendatang yang tetap harus dilayani.'}',
      confirm: 'Tutup Room',
    );
    if (!confirmed || !context.mounted) return;
  }
  admin.change(() => room.open = open);
  context.toast('Perubahan disimpan');
}

/// Profil studio, foto, jam buka, dan daftar room.
class StudioProfilePage extends StatefulWidget {
  const StudioProfilePage({super.key});

  @override
  State<StudioProfilePage> createState() => _StudioProfilePageState();
}

class _StudioProfilePageState extends State<StudioProfilePage> {
  late final _studio = context.admin.studio;
  late String _about = _studio.about;
  late String _address = _studio.address;
  late String _rules = _studio.rules;
  late String _whatsapp = _studio.whatsapp;
  late String _phone = _studio.phone;
  late final _facilities = {..._studio.facilities};
  bool _tried = false;

  void _save() {
    setState(() => _tried = true);
    if ([_about, _address, _whatsapp].any((text) => text.trim().isEmpty)) {
      return;
    }
    context.admin.saveStudio(() {
      _studio
        ..about = _about.trim()
        ..address = _address.trim()
        ..rules = _rules.trim()
        ..whatsapp = _whatsapp.trim()
        ..phone = _phone.trim()
        ..facilities = {..._facilities};
    });
    context.toast('Perubahan disimpan');
  }

  Future<void> _editPhotos() async {
    final photos = [..._studio.photos];
    final confirmed = await showPanelDialog(
      context,
      title: 'Atur foto',
      text:
          'Minimal $minPhotos foto, lebar minimal 1200 px. Klik foto buat '
          'menjadikannya sampul.',
      confirm: 'Simpan',
      canConfirm: () => photos.length >= minPhotos,
      children: (_, update) => [
        PhotoPicker(photos, onChanged: update),
        if (photos.length < minPhotos)
          PanelCaption('${photos.length} dari minimal $minPhotos foto'),
      ],
    );
    if (!confirmed || !mounted) return;
    context.admin.saveStudio(() => _studio.photos = photos);
    context.toast('Perubahan disimpan');
  }

  Future<void> _editHours() async {
    final hours = {..._studio.hours};
    String label(int hour) => '$hour:00';
    int hour(String label) => int.parse(label.split(':').first);
    final confirmed = await showPanelDialog(
      context,
      title: 'Jam buka',
      confirm: 'Simpan',
      canConfirm: () => hours.values.every((h) => h == null || h.$1 < h.$2),
      children: (_, update) => [
        for (final MapEntry(key: day, value: open) in hours.entries)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              Row(
                children: [
                  Expanded(child: PanelText(day, strong: true)),
                  AppSwitch(
                    label: day,
                    value: open != null,
                    onChanged: (on) {
                      hours[day] = on ? (openHour, closeHour) : null;
                      update();
                    },
                  ),
                ],
              ),
              if (open != null)
                FieldPair(
                  PanelSelect(
                    'Buka',
                    [for (var h = openHour; h < closeHour; h++) label(h)],
                    selected: label(open.$1),
                    onSelected: (value) {
                      hours[day] = (hour(value), open.$2);
                      update();
                    },
                  ),
                  PanelSelect(
                    'Tutup',
                    [for (var h = openHour + 1; h <= closeHour; h++) label(h)],
                    selected: label(open.$2),
                    error: open.$1 < open.$2 ? null : 'Harus setelah jam buka.',
                    onSelected: (value) {
                      hours[day] = (open.$1, hour(value));
                      update();
                    },
                  ),
                ),
            ],
          ),
        const PanelNote(
          'Booking yang sudah dibayar tetap berlaku meski jamnya berubah.',
        ),
      ],
    );
    if (!confirmed || !mounted) return;
    context.admin.saveStudio(() => _studio.hours = hours);
    context.toast('Perubahan disimpan');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    String? required(String text) => requiredError(_tried, text);
    return PanelScaffold(
      title: 'Studio & Room',
      area: PanelArea.studioProfile,
      children: [
        if (!_studio.published && _studio.offReason == null)
          PanelAlert(
            'Studio belum tampil di aplikasi',
            'Lengkapi dulu: ${_studio.missing.join(', ')}. Setelah lengkap, '
                'studio langsung tampil.',
          ),
        TwoColumns(
          main: [
            PanelCard(
              title: 'Profil studio',
              trailing: _studio.offReason != null
                  ? const StatusDot('Nonaktif', StatusKind.failed)
                  : _studio.published
                  ? const StatusDot('Tampil di aplikasi', StatusKind.success)
                  : const StatusDot('Belum tampil', StatusKind.neutral),
              children: [
                AppTextField(
                  label: 'Nama studio',
                  hint: '',
                  value: _studio.name,
                  help: 'Hubungi tim Senada kalau mau ganti nama.',
                  radius: AppRadius.field,
                  onTap: () => context.toast('Membuka WhatsApp'),
                ),
                PanelField(
                  'Tentang studio',
                  text: _about,
                  hint: 'Ceritakan singkat ruangan dan alatnya',
                  lines: 4,
                  error: required(_about),
                  onChanged: (text) => setState(() => _about = text),
                ),
                PanelField(
                  'Alamat',
                  text: _address,
                  hint: 'Alamat lengkap',
                  error: required(_address),
                  onChanged: (text) => setState(() => _address = text),
                ),
                ChipField(
                  'Fasilitas',
                  admin.facilities.keys,
                  selected: _facilities,
                  onChanged: () => setState(() {}),
                ),
                PanelField(
                  'Aturan studio',
                  text: _rules,
                  hint: 'Satu aturan per baris',
                  lines: 3,
                  onChanged: (text) => setState(() => _rules = text),
                ),
              ],
            ),
            PanelCard(
              title: 'Kontak studio',
              text: 'Dipakai tombol Hubungi Studio di aplikasi',
              children: [
                FieldPair(
                  PanelField(
                    'WhatsApp',
                    text: _whatsapp,
                    hint: '08xx',
                    error: required(_whatsapp),
                    onChanged: (text) => setState(() => _whatsapp = text),
                  ),
                  PanelField(
                    'Telepon',
                    text: _phone,
                    hint: '08xx',
                    onChanged: (text) => setState(() => _phone = text),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: PanelButton('Simpan Perubahan', onPressed: _save),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                PanelHeading(
                  'Room',
                  trailing: PanelButton.outline(
                    'Tambah Room',
                    onPressed: () => context.open('/room/baru'),
                  ),
                ),
                if (_studio.rooms.isEmpty)
                  const PanelText('Belum ada room di sini', muted: true)
                else
                  PanelTable(
                    columns: const [
                      PanelColumn('Room'),
                      PanelColumn('Tipe', width: 90),
                      PanelColumn('Kapasitas', width: 90),
                      PanelColumn('Harga / jam', width: 100, end: true),
                      PanelColumn('Dibuka', width: 60),
                    ],
                    rows: [
                      for (final room in _studio.rooms)
                        PanelRow(
                          [
                            PanelText(room.name, strong: true),
                            room.type,
                            '${room.capacity} orang',
                            rupiah(room.price),
                            AppSwitch(
                              label: room.name,
                              value: room.open,
                              onChanged: (open) =>
                                  setRoomOpen(context, room, open: open),
                            ),
                          ],
                          onTap: () => context.open(
                            '/room/${Uri.encodeComponent(room.name)}',
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ],
          side: [
            PanelCard(
              title: 'Foto',
              text: 'Foto pertama jadi sampul',
              spacing: AppSpace.md,
              children: [
                if (_studio.photos.isEmpty)
                  const PanelText('Belum ada foto.', muted: true)
                else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.tag),
                    child: Image.asset(
                      _studio.photos.first,
                      height: 180,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                  PhotoRow(
                    _studio.photos.skip(1).toList(),
                    size: const Size(96, 72),
                  ),
                ],
                PanelButton.outline('Atur Foto', onPressed: _editPhotos),
              ],
            ),
            PanelCard(
              title: 'Jam buka',
              spacing: AppSpace.md,
              children: [
                for (final day in _studio.hours.keys)
                  InfoRow(day, _studio.hoursLabel(day)),
                PanelButton.outline('Ubah Jam', onPressed: _editHours),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class EditRoomPage extends StatefulWidget {
  const EditRoomPage(this.name, {super.key});

  /// `baru` untuk room baru.
  final String name;

  @override
  State<EditRoomPage> createState() => _EditRoomPageState();
}

class _EditRoomPageState extends State<EditRoomPage> {
  late final _studio = context.admin.studio;
  late final _room = _studio.rooms
      .where((room) => room.name == widget.name)
      .firstOrNull;
  late String _name = _room?.name ?? '';
  late String _type = _room?.type ?? context.admin.roomTypes.keys.first;
  late String _size = _room?.size ?? '';
  late int _capacity = _room?.capacity ?? 0;
  late int _price = _room?.price ?? 0;
  late final _categories = {...?_room?.categories};
  bool _tried = false;

  String? get _nameProblem {
    final name = _name.trim();
    final admin = context.admin;
    if (_studio.rooms.any(
      (r) => r != _room && r.name.toLowerCase() == name.toLowerCase(),
    )) {
      return 'Sudah ada room dengan nama ini.';
    }
    if (_room != null &&
        name != _room.name &&
        admin.studioBookings.any((b) => b.room == _room.name)) {
      return 'Namanya nggak bisa diganti karena sudah dipakai di booking.';
    }
    return requiredError(_tried, _name);
  }

  void _save() {
    setState(() => _tried = true);
    if (_nameProblem != null ||
        _size.trim().isEmpty ||
        _capacity <= 0 ||
        _price <= 0) {
      return;
    }
    context.admin.saveStudio(() {
      final room = _room ?? PanelRoom('', _type, 0);
      room
        ..name = _name.trim()
        ..type = _type
        ..size = _size.trim()
        ..capacity = _capacity
        ..price = _price
        ..categories = {..._categories};
      if (_room == null) _studio.rooms.add(room);
    });
    context.toast('Perubahan disimpan');
    context.goTo('/room');
  }

  Future<void> _delete(PanelRoom room) async {
    final admin = context.admin;
    final busy = admin.upcomingIn(room).isNotEmpty;
    final confirmed = await showPanelDialog(
      context,
      title: 'Hapus room ini?',
      text:
          'Room dan alatnya hilang permanen. Selesaikan atau batalkan dulu '
          'booking yang masih aktif.',
      confirm: 'Hapus Room',
      canConfirm: () => !busy,
      children: (_, _) => [
        PanelText(room.name, strong: true),
        if (busy)
          PanelNote(
            'Masih ada ${admin.upcomingIn(room).length} booking aktif di room '
            'ini.',
          ),
      ],
    );
    if (!confirmed || !mounted) return;
    admin.change(() => _studio.rooms.remove(room));
    context.toast('Sudah dihapus');
    context.goTo('/room');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final room = _room;
    if (room == null && widget.name != 'baru') {
      return const PanelScaffold(
        title: 'Room nggak ketemu',
        back: true,
        children: [
          EmptyPanel(
            icon: 'search',
            title: 'Room nggak ketemu',
            text: 'Mungkin sudah dihapus. Cek lagi di Studio & Room.',
          ),
        ],
      );
    }
    final rent = _price * sessionHours;
    final price = admin.rules.priceOf(rent);
    String percent(String rule) => '${admin.rules.safe(rule)}%';
    String? positive(int value) => _tried && value <= 0 ? 'Wajib diisi.' : null;
    return PanelScaffold(
      title: room?.name ?? 'Tambah room',
      back: true,
      area: PanelArea.studioProfile,
      children: [
        TwoColumns(
          main: [
            PanelCard(
              title: 'Data room',
              trailing: room == null
                  ? null
                  : room.open
                  ? const StatusDot('Dibuka', StatusKind.success)
                  : const StatusDot('Ditutup', StatusKind.neutral),
              children: [
                FieldPair(
                  PanelField(
                    'Nama room',
                    text: _name,
                    hint: 'Contoh: Room 4',
                    maxLength: 24,
                    error: _nameProblem,
                    onChanged: (text) => setState(() => _name = text),
                  ),
                  PanelSelect(
                    'Tipe',
                    {
                      _type,
                      for (final type in admin.roomTypes.entries)
                        if (type.value) type.key,
                    }.toList(),
                    selected: _type,
                    onSelected: (type) => setState(() => _type = type),
                  ),
                ),
                FieldPair(
                  PanelField(
                    'Kapasitas',
                    text: _capacity == 0 ? '' : '$_capacity',
                    hint: 'Berapa orang',
                    number: true,
                    maxLength: 2,
                    help: 'orang',
                    error: positive(_capacity),
                    onChanged: (text) =>
                        setState(() => _capacity = int.tryParse(text) ?? 0),
                  ),
                  PanelField(
                    'Ukuran',
                    text: _size,
                    hint: 'Panjang × lebar',
                    maxLength: 16,
                    error: requiredError(_tried, _size),
                    onChanged: (text) => setState(() => _size = text),
                  ),
                ),
                PanelField(
                  'Harga per jam',
                  text: _price == 0 ? '' : '$_price',
                  hint: 'Contoh: 150000',
                  number: true,
                  maxLength: 7,
                  help: _price == 0 ? null : rupiah(_price),
                  error: positive(_price),
                  onChanged: (text) =>
                      setState(() => _price = int.tryParse(text) ?? 0),
                ),
                ChipField(
                  'Kategori',
                  admin.categories.keys,
                  selected: _categories,
                  onChanged: () => setState(() {}),
                ),
              ],
            ),
            ToolRow(
              start: [
                if (room != null) ...[
                  PanelButton(
                    'Hapus Room',
                    style: AppButtonStyle.text,
                    onPressed: () => _delete(room),
                  ),
                  PanelButton(
                    room.open ? 'Tutup Sementara' : 'Buka Lagi',
                    style: AppButtonStyle.text,
                    onPressed: () =>
                        setRoomOpen(context, room, open: !room.open),
                  ),
                ],
              ],
              end: [
                PanelButton.outline(
                  'Batal',
                  onPressed: () => context.goTo('/room'),
                ),
                PanelButton('Simpan', onPressed: _save),
              ],
            ),
          ],
          side: [
            PanelCard(
              title: 'Yang dibayar penyewa',
              text: 'Satu sesi, $sessionHours jam',
              spacing: AppSpace.md,
              children: [
                InfoRow('Sewa studio ($sessionHours jam)', rupiah(rent)),
                for (final fee in PanelRules.fees)
                  InfoRow(fee, rupiah(admin.rules.safe(fee))),
                InfoRow('PPN (${percent(PanelRules.tax)})', rupiah(price.tax)),
                const Divider(),
                InfoRow('Total dibayar', rupiah(price.total), strong: true),
              ],
            ),
            PanelCard(
              title: 'Yang kamu terima',
              spacing: AppSpace.md,
              children: [
                InfoRow('Sewa studio', rupiah(rent)),
                InfoRow(
                  'Komisi (${percent(PanelRules.commission)})',
                  '−${rupiah(price.commission)}',
                ),
                const Divider(),
                InfoRow(
                  'Diterima',
                  rupiah(rent - price.commission),
                  strong: true,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
