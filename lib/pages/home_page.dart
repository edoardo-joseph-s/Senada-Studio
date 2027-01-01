import 'package:material_ui/material_ui.dart';

import '../data/sample_studios.dart';
import '../models/studio.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_tab_bar.dart';
import '../widgets/map_preview.dart';
import '../widgets/promo_banner.dart';
import '../widgets/section_header.dart';
import '../widgets/studio_card.dart';
import '../widgets/studio_row.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// Sementara di memori; pindah ke akun user kalau login sudah ada.
  final _saved = <Studio>{};

  void _toggleSaved(Studio studio) {
    setState(() {
      if (!_saved.remove(studio)) _saved.add(studio);
    });
  }

  /// Pengganti navigasi sampai halaman tujuannya dibuat.
  void _comingSoon(String page) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Halaman $page belum tersedia')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppTabBar(
        active: AppTab.home,
        onSelected: (tab) {
          if (tab != AppTab.home) _comingSoon(tab.label);
        },
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: AppSpace.sm, bottom: AppSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.xl,
            children: [
              _header(),
              _banners(),
              _search(),
              _availableToday(),
              _nearest(),
              _topRated(),
              _map(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: InkWell(
              onTap: () => _comingSoon('Pilih Lokasi'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lokasi saat ini',
                    style: AppText.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpace.xs,
                    children: [
                      Flexible(
                        child: Text(
                          'Jakarta Barat',
                          overflow: TextOverflow.ellipsis,
                          style: AppText.subtitle.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      AppIcon('chevron_down', color: colors.textPrimary),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Notifikasi',
            child: Material(
              color: colors.background,
              shape: CircleBorder(side: BorderSide(color: colors.borderStrong)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _comingSoon('Notifikasi'),
                child: SizedBox.square(
                  dimension: 44,
                  child: Center(
                    child: AppIcon('bell', color: colors.textPrimary),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _banners() {
    // Banner berikutnya mengintip 20px di kanan, seperti di design.
    final width =
        MediaQuery.sizeOf(context).width - 2 * AppSpace.screen - AppSpace.md;
    return _HorizontalList(
      children: [
        SizedBox(
          width: width,
          child: PromoBanner(
            title: 'Masih ada slot malam ini',
            subtitle: 'Gema Studio kosong jam 19:00 dan 20:00',
            button: 'Lihat Slot',
            photo: 'assets/images/home/banner_slot.jpg',
            onPressed: () => _comingSoon('Pilih Jadwal'),
          ),
        ),
        SizedBox(
          width: width,
          child: PromoBanner(
            title: 'Jadwal kamu berubah?',
            subtitle: 'Ganti jam langsung dari Detail Pesanan sampai H-1',
            button: 'Lihat Pesanan',
            photo: 'assets/images/home/banner_jadwal.jpg',
            dimPhoto: true,
            onPressed: () => _comingSoon('Pesanan'),
          ),
        ),
      ],
    );
  }

  Widget _search() {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: Material(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.field),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _comingSoon('Cari'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.lg, 2, 7, 2),
                child: Row(
                  spacing: AppSpace.sm,
                  children: [
                    AppIcon('search', color: colors.textPrimary),
                    Expanded(
                      child: Text(
                        'Cari studio atau area',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(color: colors.textMuted),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Filter',
                      child: InkResponse(
                        radius: 22,
                        onTap: () => _comingSoon('Filter'),
                        child: AppIcon(
                          'filter',
                          color: colors.textPrimary,
                          size: 44,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _HorizontalList(
          gap: AppSpace.sm,
          children: [
            _CategoryChip(label: 'Semua', selected: true, onTap: () {}),
            // Di design, kategori lain membuka Hasil Pencarian.
            for (final label in const [
              'Rehearsal',
              'Recording',
              'Podcast',
              'Mixing',
            ])
              _CategoryChip(
                label: label,
                onTap: () => _comingSoon('Hasil Pencarian'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _availableToday() {
    return _Section(
      header: SectionHeader(
        title: 'Tersedia Hari Ini',
        onAction: () => _comingSoon('Hasil Pencarian'),
      ),
      child: _HorizontalList(
        children: [
          for (final studio in SampleStudios.availableToday)
            SizedBox(width: 232, child: _card(studio)),
        ],
      ),
    );
  }

  Widget _nearest() {
    return _Section(
      header: SectionHeader(
        title: 'Studio Terdekat',
        onAction: () => _comingSoon('Hasil Pencarian'),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: Column(
          children: [
            for (final (index, studio) in SampleStudios.nearest.indexed) ...[
              if (index > 0)
                Divider(height: 1, thickness: 1, color: context.colors.border),
              StudioRow(
                studio: studio,
                saved: _saved.contains(studio),
                onTap: () => _comingSoon('Detail Studio'),
                onToggleSaved: () => _toggleSaved(studio),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _topRated() {
    return _Section(
      header: SectionHeader(
        title: 'Populer & Rating Tertinggi',
        onAction: () => _comingSoon('Hasil Pencarian'),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: _card(SampleStudios.topRated, featured: true),
      ),
    );
  }

  Widget _map() {
    return _Section(
      header: SectionHeader(
        title: 'Jelajahi di Peta',
        action: 'Buka Peta',
        showArrow: true,
        onAction: () => _comingSoon('Peta'),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: MapPreview(onTap: () => _comingSoon('Peta')),
      ),
    );
  }

  Widget _card(Studio studio, {bool featured = false}) {
    return StudioCard(
      studio: studio,
      featured: featured,
      saved: _saved.contains(studio),
      onTap: () => _comingSoon('Detail Studio'),
      onToggleSaved: () => _toggleSaved(studio),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.header, required this.child});

  final Widget header;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [header, child],
    );
  }
}

class _HorizontalList extends StatelessWidget {
  const _HorizontalList({required this.children, this.gap = AppSpace.md});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: gap,
        children: children,
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.accentSubtle : colors.background,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? colors.accent : colors.borderStrong,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            child: Text(
              label,
              style: AppText.caption.copyWith(
                color: selected ? colors.accentText : colors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
