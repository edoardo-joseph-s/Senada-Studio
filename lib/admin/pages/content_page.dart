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

Future<void> _saveFaqs(AdminState admin, Iterable<Faq> faqs) =>
    admin.saveContent('faq', [for (final faq in faqs) faq.json]);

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
    final edited = Faq(question.trim(), answer.trim(), on: faq?.on ?? true);
    await _save([
      // Dicocokkan dari pertanyaannya, karena daftarnya bisa dimuat ulang.
      for (final old in admin.faqs)
        old.question == faq?.question ? edited : old,
      if (faq == null) edited,
    ], 'Perubahan disimpan');
  }

  Future<void> _save(List<Faq> faqs, String done) async {
    final admin = context.admin;
    final saved = await context.attempt(() => _saveFaqs(admin, faqs));
    if (saved && mounted) context.toast(done);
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
    await _save([
      for (final old in admin.faqs)
        if (old.question != faq.question) old,
    ], 'Sudah dihapus');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final canEdit = admin.access(PanelArea.content) == PanelAccess.edit;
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
                    PanelColumn('Tampil', width: 60),
                  ],
                  rows: [
                    for (final faq in admin.faqs)
                      PanelRow([
                        faq.question,
                        AppSwitch(
                          label: faq.question,
                          value: faq.on,
                          onChanged: canEdit
                              ? (on) => context.attempt(
                                  () => _saveFaqs(admin, [
                                    for (final old in admin.faqs)
                                      old.question == faq.question
                                          ? Faq(
                                              old.question,
                                              old.answer,
                                              on: on,
                                            )
                                          : old,
                                  ]),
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
            ],
            rows: [
              for (final p in admin.policies)
                PanelRow([
                  TwoLines(p.title, '${p.sections.length} bagian'),
                  p.version,
                  p.updated.dateLabel,
                ], onTap: () => context.open('/konten/${p.slug}')),
            ],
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
    final admin = context.admin;
    final saved = await context.attempt(
      () => admin.saveContent(policy.slug, [
        for (final MapEntry(:key, :value) in policy.sections.entries)
          {'judul': key, 'teks': (_edited[key] ?? value).trim()},
      ], version: policy.nextVersion),
    );
    if (saved && mounted) context.toast('Perubahan disimpan');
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
            PanelText(
              'Versi ${policy.version} · ${policy.updated.dateLabel}',
              muted: true,
            ),
          ],
          end: [
            PanelButton(
              'Terbitkan',
              onPressed: _edited.isEmpty ? null : edit(() => _publish(policy)),
            ),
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
                maxLength: 5000,
                error: requiredError(true, _edited[heading] ?? text),
                onChanged: (value) => setState(() => _edited[heading] = value),
              ),
          ],
        ),
      ],
    );
  }
}
