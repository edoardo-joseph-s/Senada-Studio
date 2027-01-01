import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_bookings.dart';
import '../data/panel_support.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';

class SupportPage extends StatefulWidget {
  const SupportPage({super.key});

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  var _tab = TicketStatus.open;
  SupportTicket? _selected;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final canEdit = admin.access(PanelArea.users) == PanelAccess.edit;
    final tickets = admin.tickets.where((t) => t.status == _tab).toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    final selected = tickets.contains(_selected)
        ? _selected
        : tickets.firstOrNull;
    return PanelScaffold(
      title: 'Bantuan',
      area: PanelArea.users,
      children: [
        ToolRow(
          start: [
            FilterTabs(
              {
                for (final status in TicketStatus.values)
                  status: status == TicketStatus.open
                      ? '${status.label} (${admin.openTickets})'
                      : status.label,
              },
              selected: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
          ],
          end: [
            if (selected != null && canEdit)
              PanelDropdown(
                supportHandlers,
                selected: selected.handler,
                onSelected: (handler) =>
                    admin.change(() => selected.handler = handler),
              ),
          ],
        ),
        if (selected == null)
          const EmptyPanel(
            icon: 'chat',
            title: 'Nggak ada pesan di sini',
            text: 'Pesan dari Hubungi Kami di aplikasi muncul di sini.',
          )
        else
          TwoColumns(
            sideFirst: true,
            sideWidth: 320,
            side: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.xs,
                children: [
                  for (final ticket in tickets)
                    _TicketTile(
                      ticket,
                      selected: ticket == selected,
                      onTap: () => setState(() => _selected = ticket),
                    ),
                ],
              ),
            ],
            main: [_TicketCard(selected, key: ValueKey(selected))],
          ),
      ],
    );
  }
}

class _TicketTile extends StatelessWidget {
  const _TicketTile(this.ticket, {required this.selected, required this.onTap});

  final SupportTicket ticket;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final now = context.admin.now();
    final age = now.difference(ticket.time);
    final late = ticket.status == TicketStatus.open && age.inHours >= 12;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.accentSubtle : colors.background,
        borderRadius: BorderRadius.circular(AppRadius.field),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.xxs,
              children: [
                Row(
                  spacing: AppSpace.sm,
                  children: [
                    Expanded(child: PanelText(ticket.name, strong: true)),
                    Text(
                      age.inMinutes < 60
                          ? '${age.inMinutes} menit'
                          : ticket.time.dateOnly == now.dateOnly
                          ? '${age.inHours} jam'
                          : ticket.time.dayMonth,
                      style: AppText.caption.copyWith(
                        color: late ? colors.error : colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                PanelText(ticket.title, muted: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TicketCard extends StatefulWidget {
  const _TicketCard(this.ticket, {super.key});

  final SupportTicket ticket;

  @override
  State<_TicketCard> createState() => _TicketCardState();
}

class _TicketCardState extends State<_TicketCard> {
  String _reply = '';

  /// Berubah kalau isiannya diganti dari balasan siap.
  int _filled = 0;

  Future<void> _useReady() async {
    var chosen = readyReplies.keys.first;
    final confirmed = await showPanelDialog(
      context,
      title: 'Balasan siap',
      confirm: 'Pakai',
      width: 440,
      children: (_, update) => [
        RadioRows(
          {for (final title in readyReplies.keys) title: (title, null)},
          selected: chosen,
          onChanged: (value) {
            chosen = value;
            update();
          },
        ),
      ],
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _reply = 'Halo ${widget.ticket.firstName}, ${readyReplies[chosen]}';
      _filled++;
    });
  }

  void _send() {
    final ticket = widget.ticket;
    context.admin.act('Membalas pesan ${ticket.name}', 'Bantuan', () {
      ticket
        ..replies.add(_reply.trim())
        ..status = TicketStatus.progress;
    });
    context.toast('Balasan terkirim');
  }

  /// Booking, refund, atau akun yang berhubungan dengan pesannya.
  Widget _related() {
    final admin = context.admin;
    final ticket = widget.ticket;
    final booking = admin.booking(ticket.code);
    final refund = booking == null ? null : admin.refundOf(booking);
    final user = admin.users.where((u) => u.email == ticket.email).firstOrNull;
    final (title, text, button, path) = refund != null
        ? (
            '${booking!.code} · Refund ${rupiah(refund.amount)}',
            refund.status == RefundStatus.sent
                ? 'Sudah dikirim ${refund.sentAt!.dateLabel}'
                : 'Belum dikirim, batasnya ${refund.due.dateLabel}',
            'Buka Refund',
            '/refund/${booking.code}',
          )
        : booking != null
        ? (
            '${booking.code} · ${booking.statusLabel}',
            '${booking.start.weekdayDayMonth} · ${booking.timeRange}',
            'Buka Booking',
            '/booking/${booking.code}',
          )
        : (
            ticket.email,
            user?.status ?? 'Belum punya akun',
            'Buka Pengguna',
            '/pengguna/${ticket.email}',
          );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: Row(
        spacing: AppSpace.md,
        children: [
          Expanded(child: TwoLines(title, text)),
          PanelButton.outline(button, onPressed: () => context.open(path)),
        ],
      ),
    );
  }

  Widget _bubble(String title, String text, [String? time]) => SummaryBox([
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.xs,
      children: [
        PanelText(title, strong: true),
        PanelText(text),
        if (time != null) PanelCaption(time),
      ],
    ),
  ]);

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final ticket = widget.ticket;
    final canEdit = admin.access(PanelArea.users) == PanelAccess.edit;
    return PanelCard(
      title: ticket.name,
      text: 'Lewat Hubungi Kami di aplikasi',
      children: [
        _bubble(
          ticket.title,
          ticket.text,
          '${ticket.time.longLabel}, ${ticket.time.timeLabel}',
        ),
        _related(),
        for (final reply in ticket.replies) _bubble('Balasan tim', reply),
        if (canEdit && ticket.status != TicketStatus.done) ...[
          PanelField(
            'Balasan',
            key: ValueKey((_filled, ticket.replies.length)),
            text: _reply,
            hint: 'Tulis balasan',
            lines: 4,
            onChanged: (text) => setState(() => _reply = text),
          ),
          ToolRow(
            start: [
              PanelButton(
                'Pakai Balasan Siap',
                style: AppButtonStyle.text,
                onPressed: _useReady,
              ),
            ],
            end: [
              if (ticket.status == TicketStatus.progress)
                PanelButton.outline(
                  'Tandai Selesai',
                  onPressed: () {
                    admin.act(
                      'Menyelesaikan pesan ${ticket.name}',
                      'Bantuan',
                      () => ticket.status = TicketStatus.done,
                    );
                    context.toast('Pesan ditandai selesai');
                  },
                ),
              PanelButton(
                'Kirim Balasan',
                onPressed: _reply.trim().isEmpty ? null : _send,
              ),
            ],
          ),
        ],
      ],
    );
  }
}
