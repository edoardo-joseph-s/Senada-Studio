import 'package:material_ui/material_ui.dart';

import '../models/dates.dart';
import '../models/order.dart';
import '../models/studio.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_chip.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/app_text_field.dart';
import '../widgets/order_parts.dart';
import '../widgets/overlays.dart';
import '../widgets/review_card.dart';
import '../widgets/schedule_picker.dart';
import '../widgets/section_header.dart';
import 'navigation.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage(this.studio, {super.key});

  final Studio studio;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  /// Di data contoh, Room 3 selalu penuh.
  static const _rooms = {'Room 1': true, 'Room 2': true, 'Room 3': false};

  final _note = TextEditingController();
  String _room = 'Room 1';
  DateTime? _date;
  int? _hour;

  Studio get studio => widget.studio;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  DateTime? get _start => _date == null || _hour == null
      ? null
      : _date!.add(Duration(hours: _hour!));

  Future<void> _confirm() async {
    final app = context.app;
    if (app.unpaidOrder != null) {
      context.openOrders(message: 'Selesaikan tagihan ini dulu');
      return;
    }
    final start = _start!;
    final confirmed = await showAppDialog(
      context,
      title: 'Lanjut ke Pembayaran?',
      message:
          'Kode QR cuma berlaku 5 menit. Pastikan jadwal kamu sudah benar.',
      cancel: 'Cek Lagi',
      confirm: 'Ya, Buat Kode QR',
      content: _ConfirmDetails(
        studio: studio,
        room: _room,
        start: start,
        sameDay: start.dateOnly == app.now().dateOnly,
      ),
    );
    if (!confirmed || !mounted) return;
    try {
      final order = app.createOrder(studio, _room, start, _note.text.trim());
      context.openPayment(order);
    } on BookingError catch (error) {
      if (!mounted) return;
      switch (error) {
        case BookingError.slotTaken:
          await showAppDialog(
            context,
            title: 'Slot ini baru saja terisi',
            message:
                'Ada yang lebih dulu memesan jam ${timeRangeFrom(start)}. Kamu '
                'belum dikenai biaya. Pilih jam lain, ya.',
            confirm: 'Pilih Jam Lain',
          );
          if (mounted) setState(() => _hour = null);
        case BookingError.blocked:
          final write = await showAppDialog(
            context,
            title: 'Akunmu lagi diblokir',
            message:
                'Alasannya: promosi berulang di ulasan. Kalau menurutmu keliru, '
                'kirim pesan ke tim Senada.',
            cancel: 'Tutup',
            confirm: 'Kirim Pesan',
          );
          if (write && mounted) context.openSupport();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final app = context.app;
    final today = app.now().dateOnly;
    final last = today.addDays(maxDaysAhead);
    final date = _date ??= firstFreeDate(app, studio, _room, today, last);
    final start = _start;
    final pricing = Pricing(studio.pricePerHour);
    return AppPage(
      title: 'Pilih Jadwal',
      padding: const EdgeInsets.only(top: AppSpace.sm, bottom: AppSpace.xl),
      bottom: Row(
        spacing: AppSpace.lg,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Pembayaran',
                  style: AppText.caption.copyWith(color: colors.textSecondary),
                ),
                Text(
                  start == null ? 'Pilih jam dulu' : rupiah(pricing.total),
                  style: AppText.title.copyWith(
                    color: start == null ? colors.textMuted : colors.accent,
                  ),
                ),
              ],
            ),
          ),
          AppButton(
            'Lanjut',
            padding: AppSpace.xl,
            onPressed: start == null ? null : _confirm,
          ),
        ],
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: StudioSummary(studio, detail: '${studio.priceLabel} / jam'),
        ),
        CalendarPicker(
          selected: date,
          first: today,
          last: last,
          onChanged: (value) => setState(() {
            _date = value;
            _hour = null;
          }),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            const SectionHeader(title: 'Pilih Room'),
            HorizontalList(
              gap: AppSpace.sm,
              children: [
                for (final MapEntry(key: room, value: open) in _rooms.entries)
                  AppChip(
                    label: room,
                    selected: room == _room,
                    onTap: open
                        ? () => setState(() {
                            _room = room;
                            _hour = null;
                          })
                        : null,
                  ),
              ],
            ),
          ],
        ),
        SlotPicker(
          studio: studio,
          room: _room,
          date: date,
          start: _hour,
          onChanged: (hour) => setState(() => _hour = hour),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: AppTextField(
            label: 'Catatan buat studio',
            optional: true,
            filled: false,
            hint:
                'Contoh: minta tambahan stand mic atau mau bawa alat sendiri.',
            controller: _note,
            lines: 4,
            maxLength: 200,
          ),
        ),
        if (start != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
            child: Column(
              spacing: AppSpace.md,
              children: [
                RowsCard('Ringkasan Jadwal', [
                  ('Tanggal', start.longLabel),
                  ('Ruangan', '${studio.room} · $_room'),
                  ('Waktu', '${timeRangeFrom(start)} ($sessionHours jam)'),
                ]),
                PriceCard(pricing),
              ],
            ),
          ),
      ],
    );
  }
}

class _ConfirmDetails extends StatelessWidget {
  const _ConfirmDetails({
    required this.studio,
    required this.room,
    required this.start,
    required this.sameDay,
  });

  final Studio studio;
  final String room;
  final DateTime start;
  final bool sameDay;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      spacing: AppSpace.screen,
      children: [
        DialogRows(
          rows: [
            ('Tanggal', start.shortLabel),
            ('Waktu', '${timeRangeFrom(start)} ($sessionHours jam)'),
            ('Ruangan', '${studio.room} · $room'),
          ],
          total: (
            'Total Pembayaran',
            rupiah(Pricing(studio.pricePerHour).total),
          ),
          totalColor: colors.accentText,
        ),
        if (sameDay)
          Row(
            spacing: AppSpace.md,
            children: [
              AppIcon('info', color: colors.textPrimary, size: 20),
              Expanded(
                child: Text(
                  'Sesinya hari ini, jadi booking ini nggak bisa diubah, '
                  'dibatalkan, atau di-refund.',
                  style: AppText.caption.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Kartu kecil berisi foto, nama studio, dan satu baris keterangan.
class StudioSummary extends StatelessWidget {
  const StudioSummary(this.studio, {super.key, required this.detail});

  final Studio studio;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.md),
      child: Row(
        spacing: AppSpace.md,
        children: [
          PhotoThumb(studio.photo, size: 48),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  studio.title,
                  style: AppText.subtitle.copyWith(color: colors.textPrimary),
                ),
                Text(
                  detail,
                  style: AppText.caption.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu berjudul dengan baris keterangan.
class RowsCard extends StatelessWidget {
  const RowsCard(this.title, this.rows, {super.key});

  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xs,
        children: [
          Text(
            title,
            style: AppText.subtitle.copyWith(color: context.colors.textPrimary),
          ),
          for (final (label, value) in rows) LabelValue(label, value),
        ],
      ),
    );
  }
}

/// Ringkasan di dalam dialog konfirmasi.
class DialogRows extends StatelessWidget {
  const DialogRows({
    super.key,
    required this.rows,
    required this.total,
    this.totalColor,
  });

  final List<(String, String)> rows;
  final (String, String) total;
  final Color? totalColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.tag),
      ),
      child: Column(
        spacing: AppSpace.xs,
        children: [
          for (final (label, value) in rows) LabelValue(label, value),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.sm),
            child: Divider(),
          ),
          LabelValue(
            total.$1,
            total.$2,
            labelStyle: AppText.label,
            valueStyle: AppText.subtitle,
            valueColor: totalColor,
          ),
        ],
      ),
    );
  }
}
