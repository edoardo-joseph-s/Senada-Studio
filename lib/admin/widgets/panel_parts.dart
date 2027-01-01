import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_text_field.dart';

/// Tombol 38px untuk panel.
class PanelButton extends AppButton {
  const PanelButton(
    super.label, {
    super.key,
    required super.onPressed,
    super.style,
  }) : super(height: 38);

  const PanelButton.outline(super.label, {super.key, required super.onPressed})
    : super.outline(height: 38);
}

/// Tautan teks beraksen.
class PanelLink extends StatelessWidget {
  const PanelLink(
    this.label, {
    super.key,
    required this.onTap,
    this.small = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpace.xs),
        child: Text(
          label,
          style: (small ? AppText.caption : AppText.tableStrong).copyWith(
            color: context.colors.accentText,
          ),
        ),
      ),
    );
  }
}

/// Kartu berjudul.
class PanelCard extends StatelessWidget {
  const PanelCard({
    super.key,
    this.title,
    this.text,
    this.trailing,
    this.spacing = AppSpace.lg,
    required this.children,
  });

  final String? title;
  final String? text;
  final Widget? trailing;
  final double spacing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: spacing,
        children: [
          if (title != null)
            Row(
              spacing: AppSpace.md,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.xxs,
                    children: [
                      Text(
                        title!,
                        style: AppText.subtitle.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      if (text != null)
                        Text(
                          text!,
                          style: AppText.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
          ...children,
        ],
      ),
    );
  }
}

/// Judul bagian di atas tabel.
class PanelHeading extends StatelessWidget {
  const PanelHeading(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppText.subtitle.copyWith(color: context.colors.textPrimary),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Teks 14 biasa, [muted] untuk keterangan.
class PanelText extends StatelessWidget {
  const PanelText(
    this.text, {
    super.key,
    this.muted = false,
    this.strong = false,
    this.align,
  });

  final String text;
  final bool muted;
  final bool strong;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Text(
      text,
      textAlign: align,
      style: (strong ? AppText.tableStrong : AppText.table).copyWith(
        color: muted ? colors.textSecondary : colors.textPrimary,
      ),
    );
  }
}

class PanelCaption extends StatelessWidget {
  const PanelCaption(this.text, {super.key, this.align});

  final String text;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: AppText.caption.copyWith(color: context.colors.textSecondary),
  );
}

/// Teks tebal dengan keterangan kecil di bawahnya.
class TwoLines extends StatelessWidget {
  const TwoLines(this.title, this.text, {super.key});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.xxs,
    children: [PanelText(title, strong: true), PanelCaption(text)],
  );
}

/// Label di kiri, nilai di kanan.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      spacing: AppSpace.lg,
      children: [
        PanelText(label, muted: true),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: (strong ? AppText.subtitle : AppText.table).copyWith(
              color: colors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kotak abu-abu berisi [InfoRow], dipakai di pop-up.
class SummaryBox extends StatelessWidget {
  const SummaryBox(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpace.lg),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(AppRadius.field),
    ),
    child: Column(spacing: AppSpace.md, children: children),
  );
}

/// Keterangan dengan ikon di kotak abu-abu.
class PanelNote extends StatelessWidget {
  const PanelNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.md,
        children: [
          AppIcon('info', color: colors.textSecondary, size: 20),
          Expanded(child: PanelText(text, muted: true)),
        ],
      ),
    );
  }
}

enum StatusKind { success, active, waiting, failed, neutral }

/// Status dengan titik warna.
class StatusDot extends StatelessWidget {
  const StatusDot(this.label, this.kind, {super.key});

  final String label;
  final StatusKind kind;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xs,
      ),
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.sm,
        children: [
          CircleAvatar(
            radius: 4,
            backgroundColor: switch (kind) {
              StatusKind.success => colors.success,
              StatusKind.active => colors.accent,
              StatusKind.waiting => colors.textMuted,
              StatusKind.failed => colors.error,
              StatusKind.neutral => colors.borderStrong,
            },
          ),
          Flexible(
            child: Text(
              label,
              style: AppText.caption.copyWith(color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lingkaran berisi inisial nama.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.initials, {super.key, this.size = 36});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: size / 2,
    backgroundColor: context.colors.surface,
    child: PanelText(initials, strong: true, muted: true),
  );
}

/// Kosong, gagal, atau tidak punya akses.
class EmptyPanel extends StatelessWidget {
  const EmptyPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.actions = const [],
  });

  final String icon;
  final String title;
  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.xl,
        vertical: 2 * AppSpace.xxl,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        spacing: AppSpace.lg,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: colors.surface,
            child: AppIcon(icon, color: colors.textSecondary),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              spacing: AppSpace.xs,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppText.subtitle.copyWith(color: colors.textPrimary),
                ),
                PanelText(text, muted: true, align: TextAlign.center),
              ],
            ),
          ),
          if (actions.isNotEmpty)
            Wrap(
              spacing: AppSpace.md,
              runSpacing: AppSpace.md,
              children: actions,
            ),
        ],
      ),
    );
  }
}

/// Baris alat di atas halaman: saringan di kiri, tombol di kanan.
class ToolRow extends StatelessWidget {
  const ToolRow({super.key, this.start = const [], this.end = const []});

  final List<Widget> start;
  final List<Widget> end;

  @override
  Widget build(BuildContext context) {
    Widget group(List<Widget> children) => Wrap(
      spacing: AppSpace.md,
      runSpacing: AppSpace.md,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.md,
      runSpacing: AppSpace.md,
      children: [group(start), group(end)],
    );
  }
}

/// Pilihan saringan berbentuk chip.
class FilterTabs<T> extends StatelessWidget {
  const FilterTabs(
    this.options, {
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpace.sm,
    runSpacing: AppSpace.sm,
    children: [
      for (final MapEntry(key: value, value: label) in options.entries)
        AppChip(
          label: label,
          selected: value == selected,
          onTap: () => onSelected(value),
        ),
    ],
  );
}

/// Menu pilihan di bawah [builder].
class PanelMenu extends StatelessWidget {
  const PanelMenu({
    super.key,
    required this.options,
    required this.onSelected,
    required this.builder,
    this.width = 240,
  });

  final List<String> options;
  final ValueChanged<String> onSelected;
  final Widget Function(VoidCallback open) builder;
  final double width;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MenuAnchor(
      alignmentOffset: const Offset(0, AppSpace.xs),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(colors.background),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(AppSpace.sm)),
        maximumSize: const WidgetStatePropertyAll(Size(double.infinity, 400)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.field),
            side: BorderSide(color: colors.border),
          ),
        ),
      ),
      menuChildren: [
        for (final option in options)
          MenuItemButton(
            onPressed: () => onSelected(option),
            style: MenuItemButton.styleFrom(
              minimumSize: Size(width - 2 * AppSpace.sm, 40),
              foregroundColor: colors.textPrimary,
              textStyle: AppText.table,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.tag),
              ),
            ),
            child: Text(option),
          ),
      ],
      builder: (_, controller, _) => builder(
        () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// Tombol pilihan dengan panah ke bawah.
class PanelDropdown extends StatelessWidget {
  const PanelDropdown(
    this.options, {
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return PanelMenu(
      options: options,
      onSelected: onSelected,
      builder: (open) => Semantics(
        button: true,
        child: Material(
          color: colors.background,
          shape: StadiumBorder(side: BorderSide(color: colors.borderStrong)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: open,
            child: Container(
              constraints: const BoxConstraints(minHeight: 38),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpace.sm,
                children: [
                  PanelText(selected),
                  AppIcon(
                    'chevron_down_small',
                    color: colors.textSecondary,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kolom cari 38px.
class PanelSearch extends StatelessWidget {
  const PanelSearch({
    super.key,
    required this.hint,
    this.text = '',
    this.onChanged,
    this.onSubmitted,
    this.width = 280,
    this.outlined = true,
  });

  final String hint;

  /// Isi awal.
  final String text;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final double width;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: width,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: StadiumBorder(
          side: outlined ? BorderSide(color: colors.border) : BorderSide.none,
        ),
      ),
      child: Row(
        spacing: AppSpace.sm,
        children: [
          AppIcon('search', color: colors.textSecondary, size: 20),
          Expanded(
            child: TextFormField(
              initialValue: text,
              onChanged: onChanged,
              onFieldSubmitted: onSubmitted,
              textInputAction: TextInputAction.search,
              style: AppText.table.copyWith(color: colors.textPrimary),
              cursorColor: colors.accent,
              decoration: InputDecoration.collapsed(
                hintText: hint,
                hintStyle: AppText.table.copyWith(color: colors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Isian dengan nilai awal, tanpa perlu membuat controller di halaman.
class PanelField extends StatefulWidget {
  const PanelField(
    this.label, {
    super.key,
    this.text = '',
    this.hint = '',
    this.help,
    this.error,
    this.lines = 1,
    this.maxLength,
    this.number = false,
    this.obscure = false,
    required this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final String text;
  final String hint;
  final String? help;
  final String? error;
  final int lines;
  final int? maxLength;
  final bool number;
  final bool obscure;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;

  @override
  State<PanelField> createState() => _PanelFieldState();
}

class _PanelFieldState extends State<PanelField> {
  late final _controller = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    label: widget.label,
    hint: widget.hint,
    help: widget.help,
    error: widget.error,
    lines: widget.lines,
    maxLength: widget.maxLength,
    obscure: widget.obscure,
    keyboardType: widget.number ? TextInputType.number : null,
    radius: AppRadius.field,
    controller: _controller,
    onChanged: widget.onChanged,
    onSubmitted: widget.onSubmitted == null
        ? null
        : (_) => widget.onSubmitted!(),
  );
}

/// Isian yang nilainya dipilih dari menu.
class PanelSelect extends StatelessWidget {
  const PanelSelect(
    this.label,
    this.options, {
    super.key,
    required this.selected,
    required this.onSelected,
    this.error,
  });

  final String label;
  final String? error;
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => PanelMenu(
      options: options,
      width: constraints.maxWidth,
      onSelected: onSelected,
      builder: (open) => AppTextField(
        label: label,
        hint: '',
        value: selected,
        error: error,
        trailingIcon: 'chevron_down_small',
        radius: AppRadius.field,
        onTap: open,
      ),
    ),
  );
}

/// Dua isian berdampingan.
class FieldPair extends StatelessWidget {
  const FieldPair(this.first, this.second, {super.key});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.lg,
    children: [
      Expanded(child: first),
      Expanded(child: second),
    ],
  );
}

/// Kotak centang dengan keterangan.
class CheckRow extends StatelessWidget {
  const CheckRow(
    this.label, {
    super.key,
    this.text,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String? text;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _OptionRow(
      label: label,
      text: text,
      checked: value,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      mark: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: value ? colors.accent : colors.background,
          border: Border.all(
            color: value ? colors.accent : colors.borderStrong,
          ),
          borderRadius: BorderRadius.circular(AppSpace.xs),
        ),
        child: value
            ? AppIcon('check', color: colors.background, size: 16)
            : null,
      ),
    );
  }
}

/// Pilihan tunggal. Keterangannya boleh kosong.
class RadioRows<T> extends StatelessWidget {
  const RadioRows(
    this.options, {
    super.key,
    this.label,
    required this.selected,
    required this.onChanged,
  });

  final Map<T, (String, String?)> options;
  final String? label;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        if (label != null)
          Text(
            label!,
            style: AppText.label.copyWith(color: colors.textPrimary),
          ),
        for (final MapEntry(key: value, value: (title, text))
            in options.entries)
          _OptionRow(
            label: title,
            text: text,
            checked: value == selected,
            single: true,
            onTap: () => onChanged(value),
            mark: Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: value == selected
                      ? colors.accent
                      : colors.borderStrong,
                ),
              ),
              child: value == selected
                  ? CircleAvatar(radius: 5, backgroundColor: colors.accent)
                  : null,
            ),
          ),
      ],
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    required this.text,
    required this.checked,
    required this.onTap,
    required this.mark,
    this.single = false,
  });

  final String label;
  final String? text;
  final bool checked;
  final bool single;
  final VoidCallback? onTap;
  final Widget mark;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      checked: checked,
      inMutuallyExclusiveGroup: single,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpace.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.md,
          children: [
            mark,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.xxs,
                children: [
                  PanelText(label),
                  if (text != null) PanelCaption(text!),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Kolom utama dan kolom samping, bertumpuk di layar sempit.
class TwoColumns extends StatelessWidget {
  const TwoColumns({
    super.key,
    required this.main,
    required this.side,
    this.sideWidth = 360,
    this.sideFirst = false,
  });

  final List<Widget> main;
  final List<Widget> side;
  final double sideWidth;
  final bool sideFirst;

  @override
  Widget build(BuildContext context) {
    Widget column(List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.xl,
      children: children,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 860) {
          return column(sideFirst ? [...side, ...main] : [...main, ...side]);
        }
        final sideBox = SizedBox(width: sideWidth, child: column(side));
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.xl,
          children: [
            if (sideFirst) sideBox,
            Expanded(child: column(main)),
            if (!sideFirst) sideBox,
          ],
        );
      },
    );
  }
}

/// Nama dan nilai dengan garis isi di bawahnya.
class ProgressRow extends StatelessWidget {
  const ProgressRow(
    this.label,
    this.value,
    this.fraction, {
    super.key,
    this.accent = false,
  });

  final String label;
  final String value;
  final double fraction;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      spacing: AppSpace.sm,
      children: [
        Row(
          spacing: AppSpace.sm,
          children: [
            Expanded(child: PanelText(label)),
            PanelText(value, strong: true),
          ],
        ),
        LinearProgressIndicator(
          value: fraction,
          minHeight: 8,
          borderRadius: BorderRadius.circular(AppSpace.xs),
          backgroundColor: colors.surface,
          color: accent ? colors.accent : colors.textSecondary,
        ),
      ],
    );
  }
}

/// Hal penting di atas halaman, dengan satu tombol.
class PanelAlert extends StatelessWidget {
  const PanelAlert(this.title, this.text, {super.key, this.action});

  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.screen,
        vertical: AppSpace.lg,
      ),
      decoration: BoxDecoration(
        color: colors.accentSubtle,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        spacing: AppSpace.md,
        children: [
          AppIcon('warning', color: colors.accentText, size: 20),
          Expanded(child: TwoLines(title, text)),
          ?action,
        ],
      ),
    );
  }
}
