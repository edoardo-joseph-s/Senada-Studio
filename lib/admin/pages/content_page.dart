import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../widgets/overlays.dart';
import '../../widgets/switch_row.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_content.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';
import 'banners_page.dart';

StatusDot _policyStatus(Policy policy) => policy.published
    ? const StatusDot('Terbit', StatusKind.success)
    : const StatusDot('Masih draf', StatusKind.failed);

class ContentPage extends StatefulWidget {
  const ContentPage({super.key});

  @override
  State<ContentPage> createState() => _ContentPageState();
}

class _ContentPageState extends State<ContentPage> {
  bool _faq = false;

  /// [faq] kosong berarti menambah pertanyaan baru.
  Future<void> _edit([Faq? faq]) async {
    final admin = context.admin;
    var question = faq?.question ?? '';
    var answer = faq?.answer ?? '';
    var delete = false;
    final canEdit = admin.access(PanelArea.content) == PanelAccess.edit;
    final saved = await showPanelDialog(
      context,
      title: 'Pertanyaan umum',
      width: 560,
      confirm: 'Simpan',
      canConfirm: () =>
          canEdit && question.trim().isNotEmpty && answer.trim().isNotEmpty,
      children: (context, update) => [
        PanelField(
          'Pertanyaan',
          text: question,
          hint: 'Tulis pertanyaannya',
          onChanged: (text) {
            question = text;
            update();
          },
        ),
        PanelField(
          'Jawaban',
          text: answer,
          hint: 'Tulis jawabannya',
          lines: 3,
          onChanged: (text) {
            answer = text;
            update();
          },
        ),
        if (faq != null && canEdit)
          Align(
            alignment: Alignment.centerLeft,
            child: PanelLink(
              'Hapus pertanyaan',
              onTap: () {
                delete = true;
                Navigator.pop(context, false);
              },
            ),
          ),
      ],
    );
    if (!mounted) return;
    if (delete) return _delete(faq!);
    if (!saved) return;
    admin.act(
      '${faq == null ? 'Menambah' : 'Mengubah'} pertanyaan “${question.trim()}”',
      'Konten',
      () {
        if (faq == null) {
          admin.faqs.add(Faq(question.trim(), answer.trim()));
        } else {
          faq
            ..question = question.trim()
            ..answer = answer.trim();
        }
      },
    );
    context.toast('Perubahan disimpan');
  }

  Future<void> _delete(Faq faq) async {
    final admin = context.admin;
    final confirmed = await showPanelDialog(
      context,
      title: 'Hapus pertanyaan ini?',
      text: 'Pertanyaan dan jawabannya langsung hilang dari Pusat Bantuan.',
      confirm: 'Hapus',
      children: (_, _) => [PanelText(faq.question, strong: true)],
    );
    if (!confirmed || !mounted) return;
    admin.act(
      'Menghapus pertanyaan “${faq.question}”',
      'Konten',
      () => admin.faqs.remove(faq),
    );
    context.toast('Sudah dihapus');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final canEdit = admin.access(PanelArea.content) == PanelAccess.edit;
    final drafts = admin.policies.where((p) => !p.published).length;
    return PanelScaffold(
      title: 'Konten',
      area: PanelArea.content,
      children: [
        ToolRow(
          start: [
            FilterTabs(
              const {false: 'Kebijakan', true: 'Pertanyaan Umum'},
              selected: _faq,
              onSelected: (value) => setState(() => _faq = value),
            ),
          ],
          end: [
            if (_faq)
              PanelButton(
                'Tambah Pertanyaan',
                onPressed: canEdit ? _edit : null,
              ),
          ],
        ),
        if (_faq)
          admin.faqs.isEmpty
              ? const EmptyPanel(
                  icon: 'help',
                  title: 'Belum ada pertanyaan',
                  text: 'Yang kamu tambah muncul di Pusat Bantuan.',
                )
              : PanelTable(
                  columns: const [
                    PanelColumn('Pertanyaan'),
                    PanelColumn('Dibuka 30 hari', width: 110, end: true),
                    PanelColumn('Tampil', width: 60),
                  ],
                  rows: [
                    for (final faq in admin.faqs)
                      PanelRow([
                        faq.question,
                        '${faq.opened}',
                        AppSwitch(
                          label: faq.question,
                          value: faq.on,
                          onChanged: canEdit
                              ? (on) => admin.act(
                                  '${on ? 'Menampilkan' : 'Menyembunyikan'} '
                                      'pertanyaan “${faq.question}”',
                                  'Konten',
                                  () => faq.on = on,
                                )
                              : null,
                        ),
                      ], onTap: () => _edit(faq)),
                  ],
                )
        else ...[
          PanelTable(
            columns: const [
              PanelColumn('Halaman'),
              PanelColumn('Versi', width: 80),
              PanelColumn('Terakhir diubah', width: 150),
              PanelColumn('Status', width: 140),
            ],
            rows: [
              for (final p in admin.policies)
                PanelRow([
                  TwoLines(p.title, '${p.sections.length} bagian'),
                  p.version,
                  p.updated.dateLabel,
                  _policyStatus(p),
                ], onTap: () => context.open('/konten/${p.slug}')),
            ],
          ),
          if (drafts > 0)
            PanelNote(
              '${drafts == 2 ? 'Kedua' : 'Satu'} halaman masih draf. Ganti '
              'dengan teks resmi sebelum aplikasi dirilis.',
            ),
        ],
      ],
    );
  }
}

class PolicyEditPage extends StatefulWidget {
  const PolicyEditPage(this.slug, {super.key});

  final String slug;

  @override
  State<PolicyEditPage> createState() => _PolicyEditPageState();
}

class _PolicyEditPageState extends State<PolicyEditPage> {
  final _edited = <String, String>{};

  void _store(Policy policy, String action, {bool publish = false}) {
    final admin = context.admin;
    admin.act('$action ${policy.title}', 'Konten', () {
      policy.sections.addAll(_edited);
      policy.updated = admin.now();
      if (publish) {
        policy
          ..published = true
          ..version = '${int.parse(policy.version.split('.').first) + 1}.0';
      } else {
        policy.published = false;
      }
    });
    context.toast('Perubahan disimpan');
  }

  Future<void> _publish(Policy policy) async {
    var checked = false;
    final confirmed = await showPanelDialog(
      context,
      title: 'Terbitkan ${policy.title}?',
      text:
          'Teks baru langsung tampil di aplikasi dan pengguna diminta '
          'menyetujuinya lagi.',
      confirm: 'Terbitkan',
      canConfirm: () => checked,
      children: (_, update) => [
        CheckRow(
          'Teks sudah diperiksa tim hukum',
          value: checked,
          onChanged: (value) {
            checked = value;
            update();
          },
        ),
      ],
    );
    if (!confirmed || !mounted) return;
    _store(policy, 'Menerbitkan', publish: true);
  }

  @override
  Widget build(BuildContext context) {
    final policy = context.admin.policies
        .where((p) => p.slug == widget.slug)
        .firstOrNull;
    if (policy == null) {
      return const PanelScaffold(
        title: 'Konten',
        back: true,
        children: [
          EmptyPanel(
            icon: 'document',
            title: 'Halaman nggak ketemu',
            text: 'Cari lagi dari daftar Konten.',
          ),
        ],
      );
    }
    final complete = policy.sections.keys.every(
      (key) => (_edited[key] ?? policy.sections[key]!).trim().isNotEmpty,
    );
    VoidCallback? edit(VoidCallback action) =>
        complete ? context.ifCanEdit(PanelArea.content, action) : null;
    return PanelScaffold(
      title: policy.title,
      back: true,
      area: PanelArea.content,
      children: [
        ToolRow(
          start: [
            _policyStatus(policy),
            PanelText(
              'Versi ${policy.version} · ${policy.updated.dateLabel}',
              muted: true,
            ),
          ],
          end: [
            PanelButton.outline(
              'Simpan Draf',
              onPressed: edit(() => _store(policy, 'Mengubah draf')),
            ),
            PanelButton('Terbitkan', onPressed: edit(() => _publish(policy))),
          ],
        ),
        PanelCard(
          children: [
            for (final (index, MapEntry(key: heading, value: text))
                in policy.sections.entries.indexed)
              PanelField(
                '${index + 1}. $heading',
                text: text,
                lines: 3,
                error: requiredError(true, _edited[heading] ?? text),
                onChanged: (value) => setState(() => _edited[heading] = value),
              ),
          ],
        ),
      ],
    );
  }
}
