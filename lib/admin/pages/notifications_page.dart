import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/overlays.dart';
import '../../widgets/switch_row.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_content.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';
import 'banners_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, this.promo = false});

  final bool promo;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late bool _promo = widget.promo;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final canEdit = admin.access(PanelArea.content) == PanelAccess.edit;
    return PanelScaffold(
      title: 'Notifikasi',
      area: PanelArea.content,
      children: [
        ToolRow(
          start: [
            FilterTabs(
              const {false: 'Otomatis', true: 'Promo'},
              selected: _promo,
              onSelected: (value) => setState(() => _promo = value),
            ),
          ],
          end: [
            PanelButton(
              'Buat Promo',
              onPressed: canEdit
                  ? () => context.open('/notifikasi/baru')
                  : null,
            ),
          ],
        ),
        if (_promo)
          PanelTable(
            columns: const [
              PanelColumn('Pesan'),
              PanelColumn('Penerima', width: 180),
              PanelColumn('Dikirim', width: 170),
              PanelColumn('Dibuka', width: 80, end: true),
              PanelColumn('Status', width: 120),
            ],
            rows: [
              for (final p in admin.promos)
                PanelRow([
                  TwoLines(p.title, p.text),
                  p.audienceLabel,
                  p.status == PromoStatus.draft
                      ? '—'
                      : '${p.sendAt.dateLabel}, ${p.sendAt.timeLabel}',
                  p.opened == null ? '—' : '${p.opened}%',
                  switch (p.status) {
                    PromoStatus.draft => const StatusDot(
                      'Masih draf',
                      StatusKind.neutral,
                    ),
                    PromoStatus.scheduled => const StatusDot(
                      'Terjadwal',
                      StatusKind.waiting,
                    ),
                    PromoStatus.sent => const StatusDot(
                      'Terkirim',
                      StatusKind.success,
                    ),
                  },
                ], onTap: () => context.open('/notifikasi/${p.id}')),
            ],
          )
        else ...[
          PanelTable(
            columns: const [
              PanelColumn('Notifikasi'),
              PanelColumn('Dikirim saat', width: 200),
              PanelColumn('Lewat', width: 130),
              PanelColumn('Aktif', width: 60),
            ],
            rows: [
              for (final n in admin.autoNotices)
                PanelRow([
                  TwoLines(n.title, n.text),
                  n.when,
                  n.via,
                  AppSwitch(
                    label: n.title,
                    value: n.on,
                    onChanged: canEdit
                        ? (on) => admin.act(
                            '${on ? 'Menyalakan' : 'Mematikan'} notifikasi '
                                '${n.title.toLowerCase()}',
                            'Notifikasi',
                            () => n.on = on,
                          )
                        : null,
                  ),
                ]),
            ],
          ),
          const PanelNote(
            'Pengguna bisa mematikan tiap jenis dari Profil. Notifikasi '
            'pembayaran dan refund lewat email tetap terkirim.',
          ),
        ],
      ],
    );
  }
}

class PromoEditPage extends StatefulWidget {
  const PromoEditPage(this.id, {super.key});

  final String id;

  @override
  State<PromoEditPage> createState() => _PromoEditPageState();
}

class _PromoEditPageState extends State<PromoEditPage> {
  Promo? _original;
  late Promo _draft;
  bool _ready = false;
  bool _tried = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final admin = context.admin;
    final p = admin.promos.where((p) => p.id == widget.id).firstOrNull;
    _original = p;
    _draft = Promo(
      id: p?.id ?? 'promo-${admin.now().microsecondsSinceEpoch}',
      title: p?.title ?? '',
      text: p?.text ?? '',
      page: p?.page,
      audience: p?.audience ?? PromoAudience.everyone,
      area: p?.area,
      sendAt: p?.sendAt,
      status: p?.status ?? PromoStatus.draft,
      opened: p?.opened,
    );
  }

  bool get _late => !_draft.sendAt.isAfter(context.admin.now());

  Future<void> _save() async {
    setState(() => _tried = true);
    final d = _draft;
    if (d.title.trim().isEmpty ||
        d.text.trim().isEmpty ||
        d.page == null ||
        _late) {
      return;
    }
    final scheduled = d.status == PromoStatus.scheduled;
    if (!scheduled) {
      final confirmed = await showPanelDialog(
        context,
        title: 'Jadwalkan ke ${d.count} pengguna?',
        text:
            'Dikirim ${d.sendAt.dateLabel} jam ${d.sendAt.timeLabel}. Masih '
            'bisa dibatalkan sebelum terkirim.',
        confirm: 'Jadwalkan',
      );
      if (!confirmed || !mounted) return;
      d.status = PromoStatus.scheduled;
    }
    _store('${scheduled ? 'Mengubah' : 'Menjadwalkan'} promo “${d.title}”');
    context.toast(scheduled ? 'Perubahan disimpan' : 'Promo dijadwalkan');
    context.goTo('/notifikasi?tab=promo');
  }

  void _store(String action) {
    final admin = context.admin;
    final original = _original;
    admin.act(
      action,
      'Notifikasi',
      () => original == null
          ? admin.promos.insert(0, _draft)
          : admin.promos[admin.promos.indexOf(original)] = _draft,
    );
  }

  Future<void> _cancel() async {
    final original = _original!;
    final confirmed = await showPanelDialog(
      context,
      title: 'Batalkan jadwal promo?',
      text:
          'Promo “${original.title}” nggak jadi dikirim '
          '${original.sendAt.dateLabel}. Isinya tetap tersimpan sebagai draf.',
      confirm: 'Batalkan Jadwal',
      cancel: 'Biarkan',
    );
    if (!confirmed || !mounted) return;
    context.admin.act(
      'Membatalkan jadwal promo “${original.title}”',
      'Notifikasi',
      () => original.status = PromoStatus.draft,
    );
    context.toast('Jadwal promo dibatalkan');
    context.goTo('/notifikasi?tab=promo');
  }

  @override
  Widget build(BuildContext context) {
    final d = _draft;
    final today = context.admin.now().dateOnly;
    final dates = {
      for (var i = 0; i < 30; i++) today.addDays(i).dateLabel: today.addDays(i),
    };
    final sent = d.status == PromoStatus.sent;
    VoidCallback? edit(VoidCallback action) =>
        context.ifCanEdit(PanelArea.content, action);
    return PanelScaffold(
      title: sent
          ? 'Detail promo'
          : _original == null
          ? 'Buat promo'
          : 'Edit promo',
      back: true,
      area: PanelArea.content,
      children: [
        TwoColumns(
          main: [
            if (sent) ...[
              PanelCard(
                title: 'Promo ini sudah terkirim',
                text:
                    'Dikirim ${d.sendAt.dateLabel} jam ${d.sendAt.timeLabel} '
                    'ke ${d.count} pengguna. ${d.opened}% sudah membuka.',
                spacing: AppSpace.md,
                children: [
                  InfoRow('Penerima', d.audienceLabel),
                  InfoRow('Buka halaman', d.page!),
                ],
              ),
            ] else ...[
              PanelCard(
                title: 'Pesan',
                children: [
                  PanelField(
                    'Judul',
                    text: d.title,
                    hint: 'Judul singkat',
                    error: requiredError(_tried, d.title),
                    onChanged: (text) => setState(() => d.title = text),
                  ),
                  PanelField(
                    'Isi',
                    text: d.text,
                    hint: 'Satu atau dua kalimat',
                    lines: 3,
                    error: requiredError(_tried, d.text),
                    onChanged: (text) => setState(() => d.text = text),
                  ),
                  AppPageSelect(
                    d.page,
                    tried: _tried,
                    onSelected: (page) => setState(() => d.page = page),
                  ),
                ],
              ),
              PanelCard(
                title: 'Penerima dan waktu',
                children: [
                  RadioRows(
                    const {
                      PromoAudience.everyone: (
                        'Semua yang mengizinkan promo',
                        '$promoEveryone dari 1.284 pengguna',
                      ),
                      PromoAudience.area: ('Menurut area', null),
                      PromoAudience.recent: (
                        'Pernah booking dalam 90 hari',
                        null,
                      ),
                    },
                    selected: d.audience,
                    onChanged: (value) => setState(() => d.audience = value),
                  ),
                  if (d.audience == PromoAudience.area)
                    PanelSelect(
                      'Area',
                      promoAreas.keys.toList(),
                      selected: d.area,
                      onSelected: (area) => setState(() => d.area = area),
                    ),
                  FieldPair(
                    PanelSelect(
                      'Tanggal',
                      dates.keys.toList(),
                      selected: d.sendAt.dateLabel,
                      onSelected: (date) => setState(
                        () => d.sendAt = dates[date]!.add(
                          Duration(hours: d.sendAt.hour),
                        ),
                      ),
                    ),
                    PanelSelect(
                      'Jam',
                      // Promo nggak dikirim malam hari.
                      [for (var hour = 8; hour <= 20; hour++) '$hour:00'],
                      selected: '${d.sendAt.hour}:00',
                      onSelected: (hour) => setState(
                        () => d.sendAt = d.sendAt.dateOnly.add(
                          Duration(hours: int.parse(hour.split(':').first)),
                        ),
                      ),
                    ),
                  ),
                  if (_late)
                    const PanelNote('Waktunya sudah lewat. Pilih jam lain.'),
                ],
              ),
              ToolRow(
                start: [
                  if (_original?.status == PromoStatus.scheduled)
                    PanelButton(
                      'Batalkan Jadwal',
                      style: AppButtonStyle.text,
                      onPressed: edit(_cancel),
                    ),
                  PanelButton(
                    'Kirim Tes',
                    style: AppButtonStyle.text,
                    onPressed: d.title.trim().isEmpty
                        ? null
                        : edit(
                            () => context.toast(
                              'Notifikasi tes dikirim ke HP kamu',
                            ),
                          ),
                  ),
                ],
                end: [
                  PanelButton(
                    d.status == PromoStatus.scheduled
                        ? 'Simpan Perubahan'
                        : 'Jadwalkan',
                    onPressed: edit(_save),
                  ),
                ],
              ),
            ],
          ],
          side: [
            PanelCard(
              title: 'Pratinjau',
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpace.lg),
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.field),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.md,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/logo.svg',
                        width: 32,
                        height: 32,
                      ),
                      Expanded(
                        child: TwoLines(
                          d.title.isEmpty ? 'Judul singkat' : d.title,
                          d.text.isEmpty ? 'Satu atau dua kalimat' : d.text,
                        ),
                      ),
                    ],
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
