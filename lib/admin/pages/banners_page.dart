import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/overlays.dart';
import '../../widgets/photo.dart';
import '../../widgets/promo_banner.dart';
import '../../widgets/switch_row.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_content.dart';
import '../studio/rooms_page.dart' show uploadPhoto;
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

Future<void> saveBanners(AdminState admin, List<PanelBanner> banners) =>
    admin.saveContent('banner', [for (final b in banners) b.json]);

class BannersPage extends StatelessWidget {
  const BannersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final canEdit = admin.access(PanelArea.content) == PanelAccess.edit;
    final banners = admin.banners;
    void open(Object id) => context.open('/banner/$id');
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
        if (banners.isEmpty)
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
              PanelColumn('Tampil', width: 60),
            ],
            rows: [
              for (final (index, banner) in banners.indexed)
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
                  AppSwitch(
                    label: banner.title,
                    value: banner.on,
                    onChanged: canEdit
                        ? (on) => context.attempt(() {
                            banner.on = on;
                            return saveBanners(admin, banners);
                          })
                        : null,
                  ),
                ], onTap: () => open(index)),
            ],
          ),
      ],
    );
  }
}

class BannerThumb extends StatelessWidget {
  const BannerThumb(this.photo, {super.key, this.height = 56});

  /// `null` memakai gambar bawaan aplikasi.
  final String? photo;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppSpace.sm),
    child: photo == null
        ? Image.asset(
            'assets/images/home/banner_jadwal.jpg',
            width: 112,
            height: height,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          )
        : Photo(photo, width: 112, height: height),
  );
}

/// Kolom wajib yang masih kosong, ditandai setelah tombol simpan dipencet.
String? requiredError(bool tried, String? value) =>
    tried && (value == null || value.trim().isEmpty) ? 'Wajib diisi.' : null;

const _pickPage = 'Pilih halaman';

/// Isian "Buka halaman" untuk banner.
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
  Widget build(BuildContext context) {
    final pages = {
      'Hasil Pencarian': 'pencarian',
      'Pesanan': 'pesanan',
      for (final studio in context.admin.studios)
        'Detail Studio – ${studio.name}': 'studio/${studio.id}',
    };
    return PanelSelect(
      'Buka halaman',
      [_pickPage, ...pages.keys],
      selected:
          pages.entries.where((p) => p.value == page).firstOrNull?.key ??
          _pickPage,
      error: requiredError(tried, page),
      onSelected: (name) {
        if (pages[name] case final page?) onSelected(page);
      },
    );
  }
}

class BannerEditPage extends StatefulWidget {
  const BannerEditPage(this.id, {super.key});

  /// Urutannya di daftar, atau `baru`.
  final String id;

  @override
  State<BannerEditPage> createState() => _BannerEditPageState();
}

class _BannerEditPageState extends State<BannerEditPage> {
  static const _always = 'Tanpa batas';

  /// Dikosongkan selama daftarnya belum termuat.
  PanelBanner? _loaded;
  PanelBanner get _draft => _loaded ??= PanelBanner();
  int? get _index => int.tryParse(widget.id);
  bool _tried = false;

  Future<void> _store(
    List<PanelBanner> Function(List<PanelBanner> all) edit,
    String done,
  ) async {
    final admin = context.admin;
    final saved = await context.attempt(
      () => saveBanners(admin, edit(admin.banners)),
    );
    if (!saved || !mounted) return;
    context.toast(done);
    context.goTo('/banner');
  }

  bool get _periodWrong =>
      _draft.start != null &&
      _draft.end != null &&
      !_draft.end!.isAfter(_draft.start!);

  void _save() {
    setState(() => _tried = true);
    final d = _draft;
    if (d.target == null ||
        _periodWrong ||
        [d.title, d.text, d.button].any((text) => text.trim().isEmpty)) {
      return;
    }
    _store((all) {
      final index = _index;
      return index == null ? [...all, d] : (all..[index] = d);
    }, 'Perubahan disimpan');
  }

  Future<void> _delete() async {
    final confirmed = await showPanelDialog(
      context,
      title: 'Hapus banner ini?',
      text: 'Banner langsung hilang dari Beranda dan nggak bisa dikembalikan.',
      confirm: 'Hapus',
    );
    if (!confirmed || !mounted) return;
    await _store((all) => all..removeAt(_index!), 'Banner dihapus');
  }

  Future<void> _changePhoto() async {
    final photo = await uploadPhoto(context);
    if (photo != null && mounted) setState(() => _draft.photo = photo);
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
    final banners = context.admin.banners;
    final index = _index;
    if (index != null && _loaded == null) {
      if (index >= banners.length) {
        return const PanelScaffold(
          title: 'Edit banner',
          back: true,
          area: PanelArea.content,
          children: [
            EmptyPanel(
              icon: 'image',
              title: 'Banner nggak ketemu',
              text: 'Cari lagi dari daftar banner.',
            ),
          ],
        );
      }
      _loaded = banners[index];
    }
    final d = _draft;
    VoidCallback? edit(VoidCallback action) =>
        context.ifCanEdit(PanelArea.content, action);
    Widget field(
      String label,
      String text,
      String hint,
      ValueChanged<String> onChanged, [
      int max = 100,
    ]) => PanelField(
      label,
      text: text,
      hint: hint,
      maxLength: max,
      error: requiredError(_tried, text),
      onChanged: (value) => setState(() => onChanged(value)),
    );
    final button = field(
      'Tulisan tombol',
      d.button,
      'Contoh: Lihat Slot',
      (text) => d.button = text,
      30,
    );
    return PanelScaffold(
      title: index == null ? 'Tambah banner' : 'Edit banner',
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
                    d.target,
                    tried: _tried,
                    onSelected: (page) => setState(() => d.target = page),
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
                            child: TwoLines(
                              d.photo == null ? 'Gambar bawaan' : 'Terpasang',
                              'Paling pas 1200 × 600 px',
                            ),
                          ),
                          PanelButton.outline(
                            'Ganti',
                            onPressed: edit(_changePhoto),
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
                if (index != null)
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
