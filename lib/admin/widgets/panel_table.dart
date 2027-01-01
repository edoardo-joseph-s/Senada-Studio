import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_icon.dart';
import 'panel_parts.dart';

/// [width] kosong berarti kolomnya mengisi sisa lebar.
class PanelColumn {
  const PanelColumn(this.label, {this.width, this.end = false});

  final String label;
  final double? width;
  final bool end;
}

class PanelRow {
  const PanelRow(this.cells, {this.onTap, this.selected = false});

  /// Teks biasa atau widget.
  final List<Object> cells;
  final VoidCallback? onTap;
  final bool selected;
}

/// Tabel dengan halaman. [noun] muncul di kaki, mis. `1–10 dari 24 booking`.
class PanelTable extends StatefulWidget {
  const PanelTable({
    super.key,
    required this.columns,
    required this.rows,
    this.noun,
    this.pageSize = 10,
    this.footer,
  });

  final List<PanelColumn> columns;
  final List<PanelRow> rows;
  final String? noun;
  final int pageSize;

  /// Mengganti kaki tabel bawaan.
  final Widget? footer;

  @override
  State<PanelTable> createState() => _PanelTableState();
}

class _PanelTableState extends State<PanelTable> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final total = widget.rows.length;
    final pages = (total / widget.pageSize).ceil();
    final page = _page.clamp(0, pages == 0 ? 0 : pages - 1);
    final first = page * widget.pageSize;
    final rows = widget.rows.skip(first).take(widget.pageSize).toList();
    // Di layar sempit tabelnya digeser ke samping, kolomnya tidak diremas.
    final minWidth = widget.columns.fold(
      2 * AppSpace.screen + (widget.columns.length - 1) * AppSpace.xl,
      (sum, column) => sum + (column.width ?? 180),
    );
    final footer =
        widget.footer ??
        (widget.noun == null ? null : _footer(first, rows.length, total, page));

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: constraints.maxWidth < minWidth
                      ? minWidth
                      : constraints.maxWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ColoredBox(
                        color: colors.surface,
                        child: _cells([
                          for (final column in widget.columns)
                            PanelCaption(column.label),
                        ]),
                      ),
                      for (final row in rows) ...[
                        const Divider(),
                        InkWell(
                          onTap: row.onTap,
                          child: Ink(
                            color: row.selected ? colors.accentSubtle : null,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 59),
                              child: Center(child: _cells(row.cells)),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (footer != null) ...[const Divider(), footer],
            ],
          ),
        ),
      ),
    );
  }

  Widget _cells(List<Object> cells) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpace.screen,
      vertical: AppSpace.md,
    ),
    child: Row(
      spacing: AppSpace.xl,
      children: [
        for (final (index, column) in widget.columns.indexed)
          _sized(
            column,
            Align(
              alignment: column.end
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: switch (cells[index]) {
                final Widget widget => widget,
                final text => PanelText('$text'),
              },
            ),
          ),
      ],
    ),
  );

  Widget _sized(PanelColumn column, Widget child) => column.width == null
      ? Expanded(child: child)
      : SizedBox(width: column.width, child: child);

  Widget _footer(int first, int shown, int total, int page) {
    final paged = total > widget.pageSize;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.screen,
        vertical: AppSpace.md,
      ),
      child: Row(
        spacing: AppSpace.sm,
        children: [
          Expanded(
            child: PanelCaption(
              paged
                  ? '${first + 1}–${first + shown} dari $total ${widget.noun}'
                  : '$total ${widget.noun}',
            ),
          ),
          if (paged) ...[
            _PagerButton(
              'chevron_left',
              label: 'Sebelumnya',
              onPressed: page == 0
                  ? null
                  : () => setState(() => _page = page - 1),
            ),
            _PagerButton(
              'chevron_right',
              label: 'Berikutnya',
              onPressed: first + shown >= total
                  ? null
                  : () => setState(() => _page = page + 1),
            ),
          ],
        ],
      ),
    );
  }
}

class _PagerButton extends StatelessWidget {
  const _PagerButton(this.icon, {required this.label, required this.onPressed});

  final String icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      style: IconButton.styleFrom(
        side: BorderSide(
          color: onPressed == null ? colors.border : colors.borderStrong,
        ),
      ),
      icon: AppIcon(
        icon,
        size: 16,
        color: onPressed == null ? colors.textDisabled : colors.textPrimary,
      ),
    );
  }
}
