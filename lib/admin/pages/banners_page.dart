import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/overlays.dart';
import '../../widgets/promo_banner.dart';
import '../../widgets/switch_row.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_content.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

class BannersPage extends StatelessWidget {
  const BannersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final canEdit = admin.access(PanelArea.content) == PanelAccess.edit;
    void open(String id) => context.open('/banner/$id');
    return PanelScaffold(
      title: 'Banner Beranda',
      area: PanelArea.content,
      children: [
        ToolRow(
          start: const [
            PanelText(
              'Tampil bergantian di Beranda, dari atas ke bawah.',
              muted: true,
            ),
          ],
          end: [
            PanelButton(
              'Tambah Banner',
              onPressed: canEdit ? () => open('baru') : null,
            ),
          ],
        ),
        if (admin.banners.isEmpty)
          const EmptyPanel(
            icon: 'image',
            title: 'Belum ada banner',
            text: 'Banner yang kamu tambah muncul di Beranda aplikasi.',
          )
        else
          PanelTable(
            columns: const [
              PanelColumn('Banner'),
              PanelColumn('Tombol', width: 130),
              PanelColumn('Tayang', width: 170),
              PanelColumn('Dibuka', width: 80, end: true),
              PanelColumn('Tampil', width: 60),
            ],
            rows: [
              for (final banner in admin.banners)
                PanelRow([
                  Row(
                    spacing: AppSpace.md,
                    children: [
                      BannerThumb(banner.photo),
                      Expanded(child: TwoLines(banner.title, banner.text)),
                    ],
                  ),
                  banner.button,
                  banner.schedule,
                  banner.opened == null ? '—' : '${banner.opened}',
                  AppSwitch(
                    label: banner.title,
                    value: banner.on,
                    onChanged: canEdit
                        ? (on) => admin.act(
                            '${on ? 'Menyalakan' : 'Mematikan'} banner '
                                '“${banner.title}”',
                            'Banner',
                            () => banner.on = on,
                          )
                        : null,
                  ),
                ], onTap: () => open(banner.id)),
            ],
          ),
      ],
    );
  }
}

class BannerThumb extends StatelessWidget {
  const BannerThumb(this.photo, {super.key, this.height = 56});

  final String photo;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppSpace.sm),
    child: Image.asset(
      photo,
      width: 112,
      height: height,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    ),
  );
}

/// Kolom wajib yang masih kosong, ditandai setelah tombol simpan dipencet.
String? requiredError(bool tried, String? value) =>
    tried && (value == null || value.trim().isEmpty) ? 'Wajib diisi.' : null;

const _pickPage = 'Pilih halaman';

/// Isian "Buka halaman" untuk banner dan promo.
class AppPageSelect extends StatelessWidget {
  const AppPageSelect(
    this.page, {
    super.key,
    required this.tried,
    required this.onSelected,
  });

  final String? page;
  final bool tried;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => PanelSelect(
    'Buka halaman',
    appPages,
    selected: page ?? _pickPage,
    error: requiredError(tried, page),
    onSelected: onSelected,
  );
}

class BannerEditPage extends StatefulWidget {
  const BannerEditPage(this.id, {super.key});

  final String id;

  @override
  State<BannerEditPage> createState() => _BannerEditPageState();
}

class _BannerEditPageState extends State<BannerEditPage> {
  static const _always = 'Tanpa batas';
  // shortcut: gambar dipilih dari contoh. Pakai unggah berkas kalau tempat
  // penyimpanannya sudah ada di backend.
  static const _photos = {
    'assets/images/home/banner_slot.jpg': 'studio-malam.jpg',
    'assets/images/home/banner_jadwal.jpg': 'jadwal.jpg',
    'assets/images/home/irama_space.jpg': 'ruang-latihan.jpg',
    'assets/images/home/gema_studio.jpg': 'ruang-rekaman.jpg',
  };

  PanelBanner? _original;
  late PanelBanner _draft;
  bool _ready = false;
  bool _tried = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final admin = context.admin;
    final b = admin.banners.where((b) => b.id == widget.id).firstOrNull;
    _original = b;
    _draft = b == null
        ? PanelBanner(id: 'banner-${admin.now().microsecondsSinceEpoch}')
        : PanelBanner(
            id: b.id,
            title: b.title,
            text: b.text,
            button: b.button,
            page: b.page,
            photo: b.photo,
            start: b.start,
            end: b.end,
            opened: b.opened,
            on: b.on,
          );
  }

  bool get _periodWrong =>
      _draft.start != null &&
      _draft.end != null &&
      !_draft.end!.isAfter(_draft.start!);

  void _save() {
    setState(() => _tried = true);
    final d = _draft;
    if (d.page == null ||
        _periodWrong ||
        [d.title, d.text, d.button].any((text) => text.trim().isEmpty)) {
      return;
    }
    final admin = context.admin;
    final original = _original;
    admin.act(
      '${original == null ? 'Menambah' : 'Mengubah'} banner “${d.title}”',
      'Banner',
      () => original == null
          ? admin.banners.add(d)
          : admin.banners[admin.banners.indexOf(original)] = d,
    );
    context.toast('Perubahan disimpan');
    context.goTo('/banner');
  }

  Future<void> _delete() async {
    final admin = context.admin;
    final confirmed = await showPanelDialog(
      context,
      title: 'Hapus banner ini?',
      text: 'Banner langsung hilang dari Beranda dan nggak bisa dikembalikan.',
      confirm: 'Hapus',
    );
    if (!confirmed || !mounted) return;
    admin.act(
      'Menghapus banner “${_original!.title}”',
      'Banner',
      () => admin.banners.remove(_original),
    );
    context.toast('Banner dihapus');
    context.goTo('/banner');
  }

  /// Tanggal dan jam; tanggal `Tanpa batas` mengosongkan jadwalnya.
  Widget _when(
    String label,
    DateTime? value,
    int defaultHour,
    ValueChanged<DateTime?> onChanged,
  ) {
    final today = context.admin.now().dateOnly;
    final dates = {
      _always: null,
      for (var i = 0; i < 30; i++) today.addDays(i).dateLabel: today.addDays(i),
      // Jadwal lama tetap bisa dibaca walau tanggalnya sudah lewat.
      if (value != null) value.dateLabel: value.dateOnly,
    };
    return FieldPair(
      PanelSelect(
        label,
        dates.keys.toList(),
        selected: value?.dateLabel ?? _always,
        onSelected: (choice) => setState(
          () => onChanged(
            dates[choice]?.add(Duration(hours: value?.hour ?? defaultHour)),
          ),
        ),
      ),
      value == null
          ? const SizedBox()
          : PanelSelect(
              'Jam',
              [for (var hour = 0; hour < 24; hour++) _hour(hour)],
              selected: _hour(value.hour),
              onSelected: (choice) => setState(
                () => onChanged(
                  value.dateOnly.add(
                    Duration(hours: int.parse(choice.substring(0, 2))),
                  ),
                ),
              ),
            ),
    );
  }

  static String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';

  @override
  Widget build(BuildContext context) {
    final d = _draft;
    VoidCallback? edit(VoidCallback action) =>
        context.ifCanEdit(PanelArea.content, action);
    Widget field(
      String label,
      String text,
      String hint,
      ValueChanged<String> onChanged,
    ) => PanelField(
      label,
      text: text,
      hint: hint,
      error: requiredError(_tried, text),
      onChanged: (value) => setState(() => onChanged(value)),
    );
    final button = field(
      'Tulisan tombol',
      d.button,
      'Contoh: Lihat Slot',
      (text) => d.button = text,
    );
    return PanelScaffold(
      title: _original == null ? 'Tambah banner' : 'Edit banner',
      back: true,
      area: PanelArea.content,
      children: [
        TwoColumns(
          sideWidth: 392,
          main: [
            PanelCard(
              title: 'Isi banner',
              children: [
                field('Judul', d.title, 'Judul singkat', (t) => d.title = t),
                field('Keterangan', d.text, 'Satu kalimat', (t) => d.text = t),
                FieldPair(
                  button,
                  AppPageSelect(
                    d.page,
                    tried: _tried,
                    onSelected: (page) => setState(() => d.page = page),
                  ),
                ),
                _when('Mulai tayang', d.start, 9, (date) => d.start = date),
                _when('Selesai', d.end, 21, (date) => d.end = date),
                if (_periodWrong)
                  const PanelNote('Selesainya harus setelah mulai tayang.'),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.sm,
                  children: [
                    Text(
                      'Gambar',
                      style: AppText.label.copyWith(
                        color: context.colors.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(AppSpace.md),
                      decoration: BoxDecoration(
                        border: Border.all(color: context.colors.border),
                        borderRadius: BorderRadius.circular(AppRadius.field),
                      ),
                      child: Row(
                        spacing: AppSpace.md,
                        children: [
                          BannerThumb(d.photo, height: 64),
                          Expanded(
                            child: TwoLines(_photos[d.photo]!, '1200 × 600 px'),
                          ),
                          PanelButton.outline(
                            'Ganti',
                            onPressed: edit(() {
                              final photos = _photos.keys.toList();
                              final next = photos.indexOf(d.photo) + 1;
                              setState(
                                () => d.photo = photos[next % photos.length],
                              );
                              context.toast('Gambar banner diganti');
                            }),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            ToolRow(
              start: [
                if (_original != null)
                  PanelButton(
                    'Hapus Banner',
                    style: AppButtonStyle.text,
                    onPressed: edit(_delete),
                  ),
              ],
              end: [
                PanelButton.outline(
                  'Batal',
                  onPressed: () => context.goTo('/banner'),
                ),
                PanelButton('Simpan', onPressed: edit(_save)),
              ],
            ),
          ],
          side: [
            PanelCard(
              title: 'Pratinjau di Beranda',
              text: 'Lebar 350 px, seperti di aplikasi',
              children: [
                // Tombolnya cuma contoh, jadi tidak bisa dipencet.
                IgnorePointer(
                  child: PromoBanner(
                    title: d.title.isEmpty ? 'Judul singkat' : d.title,
                    subtitle: d.text.isEmpty ? 'Satu kalimat' : d.text,
                    button: d.button.isEmpty ? 'Lihat Slot' : d.button,
                    photo: d.photo,
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
