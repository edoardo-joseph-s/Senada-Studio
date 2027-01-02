import 'package:material_ui/material_ui.dart';

import '../data/api.dart';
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
  final _note = TextEditingController();
  String? _roomId;
  DateTime? _date;
  int? _hour;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _confirm(
    Studio studio,
    Room room,
    Pricing pricing,
    DateTime start,
  ) async {
    final app = context.app;
    if (app.unpaidOrder != null) {
      context.openOrders(message: 'Selesaikan tagihan ini dulu');
      return;
    }
    final rules = app.rules!;
    final time = timeRangeOf(start, pricing.hours);
    final confirmed = await showAppDialog(
      context,
      title: 'Lanjut ke Pembayaran?',
      message:
          'Kode QR cuma berlaku ${rules.payMinutes} menit. Pastikan jadwal '
          'kamu sudah benar.',
      cancel: 'Cek Lagi',
      confirm: 'Ya, Buat Kode QR',
      content: _ConfirmDetails(
        rows: [
          ('Tanggal', start.shortLabel),
          ('Waktu', '$time (${pricing.hours} jam)'),
          ('Ruangan', '${room.type} · ${room.name}'),
        ],
        total: pricing.total,
        // Sudah lewat batas ubah jadwal, jadi tidak bisa diapa-apakan lagi.
        isFinal:
            !rules.sameDayRefund &&
            start.dateOnly
                .addDays(-rules.changeDays)
                .isBefore(app.now().dateOnly),
      ),
    );
    if (!confirmed || !mounted) return;
    Order? order;
    ApiError? rejected;
    await context.attempt(() async {
      try {
        order = await app.createOrder(studio, room, start, _note.text.trim());
      } on ApiError catch (error) {
        if (error.data.isEmpty) rethrow;
        rejected = error;
      }
    });
    if (!mounted) return;
    if (order != null) return context.openPayment(order!);
    final data = rejected?.data ?? const {};
    if (data['slotTerisi'] == true) {
      await showAppDialog(
        context,
        title: 'Slot ini baru saja terisi',
        message:
            'Ada yang lebih dulu memesan jam $time. Kamu belum dikenai biaya. '
            'Pilih jam lain, ya.',
        confirm: 'Pilih Jam Lain',
      );
      if (mounted) setState(() => _hour = null);
      app.touch({'slots'});
    } else if (data['diblokir'] == true) {
      await context.showBlocked('${data['alasan']}');
    } else if (data['kode'] != null) {
      context.openOrders(message: 'Selesaikan tagihan ini dulu');
    } else if (rejected != null) {
      context.toast(rejected!.message, icon: 'info');
    }
  }

  /// Tanggal terdekat yang masih punya sesi kosong. Diperiksa satu per satu
  /// sampai ketemu.
  DateTime _firstFree(Studio studio, DateTime today, DateTime last) {
    for (var date = today; !date.isAfter(last); date = date.addDays(1)) {
      final day = context.app.schedule(studio, date);
      if (day == null || studio.rooms.any((room) => !day.isFull(room.id))) {
        return date;
      }
    }
    return today;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final app = context.app;
    final studio = app.studio(widget.studio);
    final rules = app.rules;
    if (studio == null || rules == null || studio.rooms.isEmpty) {
      return AppPage(
        title: 'Pilih Jadwal',
        empty: studio != null && rules != null
            ? const EmptyState(
                icon: 'calendar',
                title: 'Belum ada room',
                message: 'Studio ini belum membuka room buat dipesan.',
              )
            : LoadState(
                app.studioError(widget.studio) ?? app.errorOf('/konten/aturan'),
                onRetry: app.touch,
              ),
        children: const [],
      );
    }
    final today = app.now().dateOnly;
    final last = today.addDays(rules.maxDaysAhead);
    final date = _date ?? _firstFree(studio, today, last);
    final day = app.schedule(studio, date);
    final rooms = studio.rooms;
    final room =
        rooms.where((r) => r.id == _roomId).firstOrNull ??
        rooms.where((r) => day != null && !day.isFull(r.id)).firstOrNull ??
        rooms.first;
    // Jam yang dipilih bisa keburu diambil orang selama halaman ini terbuka.
    final hour = _hour != null && day?.sessionStart(room.id, _hour!) == _hour
        ? _hour
        : null;
    final start = hour == null ? null : date.add(Duration(hours: hour));
    final pricing = rules.priceOf(room.pricePerHour);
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
            onPressed: start == null
                ? null
                : () => _confirm(studio, room, pricing, start),
          ),
        ],
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: StudioSummary(
            studio,
            detail: '${rupiah(room.pricePerHour)} / jam',
          ),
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
                for (final option in rooms)
                  AppChip(
                    label: option.name,
                    selected: option.id == room.id,
                    onTap: day?.isFull(option.id) ?? false
                        ? null
                        : () => setState(() {
                            _roomId = option.id;
                            _hour = null;
                          }),
                  ),
              ],
            ),
          ],
        ),
        SlotPicker(
          day: day,
          error: app.scheduleError(studio, date),
          roomId: room.id,
          start: hour,
          onChanged: (hour) => setState(() {
            _date = date;
            _roomId = room.id;
            _hour = hour;
          }),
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
                  ('Ruangan', '${room.type} · ${room.name}'),
                  (
                    'Waktu',
                    '${timeRangeOf(start, pricing.hours)} '
                        '(${pricing.hours} jam)',
                  ),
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
    required this.rows,
    required this.total,
    required this.isFinal,
  });

  final List<(String, String)> rows;
  final int total;
  final bool isFinal;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      spacing: AppSpace.screen,
      children: [
        DialogRows(
          rows: rows,
          total: ('Total Pembayaran', rupiah(total)),
          totalColor: colors.accentText,
        ),
        if (isFinal)
          Row(
            spacing: AppSpace.md,
            children: [
              AppIcon('info', color: colors.textPrimary, size: 20),
              Expanded(
                child: Text(
                  'Sesinya sudah dekat, jadi booking ini nggak bisa diubah, '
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
                  studio.name,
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
