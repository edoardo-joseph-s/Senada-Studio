import 'package:material_ui/material_ui.dart';

import '../models/dates.dart';
import '../models/order.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_chip.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/app_text_field.dart';
import '../widgets/menu_row.dart';
import '../widgets/overlays.dart';
import '../widgets/switch_row.dart';

const _maxMessage = 500;

class SupportPage extends StatefulWidget {
  const SupportPage({super.key, this.order});

  /// Pesanan yang langsung terpilih di Booking terkait.
  final Order? order;

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  static const _topics = ['Pembayaran', 'Refund', 'Jadwal', 'Akun', 'Lainnya'];

  final _message = TextEditingController();
  String _topic = _topics.first;
  late Order? _order = widget.order;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _pickOrder() async {
    FocusScope.of(context).unfocus();
    final orders = context.app.orders ?? const <Order>[];
    // -1 berarti tanpa pesanan, null berarti lembarnya ditutup.
    final index = await showAppSheet<int>(
      context,
      title: 'Booking terkait',
      child: Builder(
        builder: (context) => Column(
          children: [
            for (final (index, order) in orders.indexed)
              MenuRow(
                icon: 'ticket',
                label: '${order.code}\n${order.studio.name}',
                detail: order.start.dayMonth,
                showArrow: false,
                onTap: () => Navigator.pop(context, index),
              ),
            MenuRow(
              icon: 'close',
              label: 'Nggak ada',
              showArrow: false,
              onTap: () => Navigator.pop(context, -1),
            ),
          ],
        ),
      ),
    );
    if (index != null && mounted) {
      setState(() => _order = index < 0 ? null : orders[index]);
    }
  }

  Future<void> _send() async {
    String? id;
    await context.attempt(() async {
      id = await context.app.askSupport(
        _topic,
        _message.text.trim(),
        order: _order,
      );
    });
    if (id == null || !mounted) return;
    context.toast('Pertanyaan terkirim');
    context.replace(SupportChatPage(id!));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = AppText.label.copyWith(color: colors.textPrimary);
    final order = _order;
    return AppPage(
      title: 'Kirim Pertanyaan',
      bottom: AppButton(
        'Kirim',
        onPressed: _message.text.trim().isEmpty ? null : _send,
      ),
      children: [
        Text(
          'Tim Senada membalas di sini setiap hari, jam 08:00–22:00.',
          style: AppText.body.copyWith(color: colors.textSecondary),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.sm,
          children: [
            Text('Soal apa?', style: label),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                for (final topic in _topics)
                  AppChip(
                    label: topic,
                    selected: topic == _topic,
                    onTap: () => setState(() => _topic = topic),
                  ),
              ],
            ),
          ],
        ),
        AppTextField(
          label: 'Pertanyaanmu',
          hint: 'Ceritain masalahnya',
          controller: _message,
          lines: 4,
          maxLength: _maxMessage,
          onChanged: (_) => setState(() {}),
        ),
        if (context.app.orders?.isNotEmpty ?? false)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              Text('Booking terkait (opsional)', style: label),
              Material(
                color: colors.background,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.field),
                  side: BorderSide(color: colors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _pickOrder,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                      vertical: AppSpace.md,
                    ),
                    child: Row(
                      spacing: AppSpace.md,
                      children: [
                        AppIcon('ticket', color: colors.textPrimary),
                        Expanded(
                          child: order == null
                              ? Text(
                                  'Pilih booking',
                                  style: AppText.body.copyWith(
                                    color: colors.textMuted,
                                  ),
                                )
                              : TitleText(
                                  order.code,
                                  '${order.studio.name}'
                                  ' · ${order.start.weekdayDayMonth}',
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Percakapan dengan tim Senada.
class SupportChatPage extends StatefulWidget {
  const SupportChatPage(this.id, {super.key});

  final String id;

  @override
  State<SupportChatPage> createState() => _SupportChatPageState();
}

class _SupportChatPageState extends State<SupportChatPage> {
  final _text = TextEditingController();
  final _end = GlobalKey();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final sent = await context.attempt(
      () => context.app.replySupport(widget.id, _text.text.trim()),
    );
    if (!sent || !mounted) return;
    setState(_text.clear);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final end = _end.currentContext;
      if (end != null) Scrollable.ensureVisible(end);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    final app = context.app;
    final chat = app.supportChats?.where((c) => c.id == widget.id).firstOrNull;
    final messages = chat?.messages ?? const [];
    final ready = _text.text.trim().isNotEmpty;
    return AppPage(
      title: 'Tim Senada',
      bottom: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: AppSpace.sm,
        children: [
          Expanded(
            child: AppTextField(
              hint: 'Tulis pesan',
              controller: _text,
              maxLength: _maxMessage,
              onChanged: (_) => setState(() {}),
            ),
          ),
          Semantics(
            button: true,
            enabled: ready,
            label: 'Kirim pesan',
            child: Material(
              color: ready ? colors.accent : colors.surface,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: ready ? _send : null,
                child: SizedBox.square(
                  dimension: 48,
                  child: Center(
                    child: AppIcon(
                      'arrow_up',
                      color: ready ? colors.background : colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      empty: chat == null
          ? LoadState(app.errorOf('/bantuan'), onRetry: app.touch)
          : null,
      children: [
        for (final (index, message) in messages.indexed) ...[
          if (index == 0 ||
              message.at.dateOnly != messages[index - 1].at.dateOnly)
            Text(
              message.at.longLabel,
              textAlign: TextAlign.center,
              style: caption,
            ),
          _Bubble(message),
        ],
        if (messages.isNotEmpty)
          Text(
            chat!.closed
                ? 'Percakapan ini sudah selesai. Kirim pesan lagi kalau masih '
                      'butuh bantuan.'
                : messages.last.mine
                ? 'Terkirim. Nanti ada notifikasi begitu dibalas.'
                : '',
            key: _end,
            textAlign: TextAlign.center,
            style: caption,
          ),
      ],
    );
  }
}

/// Pesan penyewa di kanan, balasan tim Senada di kiri.
class _Bubble extends StatelessWidget {
  const _Bubble(this.message);

  final SupportMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = message.mine ? colors.background : colors.textPrimary;
    return Align(
      alignment: message.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 272),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.md,
        ),
        decoration: BoxDecoration(
          color: message.mine ? colors.accent : colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.xs,
          children: [
            Text(message.text, style: AppText.body.copyWith(color: color)),
            Text(
              message.at.timeLabel,
              style: AppText.caption.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
