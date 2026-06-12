import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

typedef AdminCellBuilder = Widget Function(
  BuildContext context,
  Map<String, dynamic> row,
  int rowIndex,
);

class AdminDataColumn {
  const AdminDataColumn({
    required this.labelKey,
    this.width,
    required this.cellBuilder,
  });
  final String labelKey;
  final double? width;
  final AdminCellBuilder cellBuilder;
}

class AdminStatusBadge extends StatelessWidget {
  const AdminStatusBadge({super.key, required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase().trim();
    late Color bg;
    late Color fg;
    late Color dot;
    late String key;
    if (s == 'actif' || s == 'publie' || s == 'active') {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF16A34A);
      dot = fg;
      key = 'admin_ui.status.actif';
    } else if (s == 'inactif' || s == 'archive' || s == 'inactive') {
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFFDC2626);
      dot = fg;
      key = 'admin_ui.status.inactif';
    } else if (s == 'paye' || s == 'payé' || s == 'paid') {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF16A34A);
      dot = fg;
      key = 'admin_ui.status.paye';
    } else if (s == 'partiel' || s == 'partial') {
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFFD97706);
      dot = fg;
      key = 'admin_ui.status.partiel';
    } else if (s == 'retard' || s == 'overdue') {
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFFDC2626);
      dot = fg;
      key = 'admin_ui.status.retard';
    } else if (s == 'programmee' || s == 'programmée' || s == 'scheduled') {
      bg = const Color(0xFFDBEAFE);
      fg = const Color(0xFF1D4ED8);
      dot = fg;
      key = 'admin_ui.seance.statut_programmee';
    } else if (s == 'effectuee' ||
        s == 'effectuée' ||
        s == 'terminee' ||
        s == 'terminée' ||
        s == 'done') {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF16A34A);
      dot = fg;
      key = 'admin_ui.seance.statut_effectuee';
    } else if (s == 'annulee' || s == 'annulée' || s == 'cancelled') {
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFFDC2626);
      dot = fg;
      key = 'admin_ui.seance.statut_annulee';
    } else if (s == 'approuve' || s == 'approved') {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF16A34A);
      dot = fg;
      key = 'admin_ui.status.approuve';
    } else if (s == 'refuse' || s == 'refused' || s == 'rejete') {
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFFDC2626);
      dot = fg;
      key = 'admin_ui.status.refuse';
    } else if (s == 'parti' || s == 'left' || s == 'départ') {
      bg = const Color(0xFFF3F4F6);
      fg = const Color(0xFF6B7280);
      dot = fg;
      key = 'admin_ui.status.parti';
    } else if (s == 'brouillon' || s == 'draft') {
      bg = const Color(0xFFF3F4F6);
      fg = const Color(0xFF6B7280);
      dot = fg;
      key = 'admin_ui.status.brouillon';
    } else if (s == 'suspendu' || s == 'suspended') {
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFFB45309);
      dot = fg;
      key = 'admin_ui.status.suspendu';
    } else if (s == 'expire' || s == 'expiré' || s == 'expired') {
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFFB91C1C);
      dot = fg;
      key = 'admin_ui.status.expire';
    } else {
      bg = const Color(0xFFFEF9C3);
      fg = const Color(0xFFCA8A04);
      dot = fg;
      key = 'admin_ui.status.attente';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            key.tr(),
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class AdminTableIconActions extends StatelessWidget {
  const AdminTableIconActions({
    super.key,
    this.onView,
    this.onEdit,
    this.onDelete,
    this.onPdf,
    this.onReceipt,
    this.onMoveUp,
    this.onMoveDown,
    this.showReorder = false,
  });

  final VoidCallback? onView;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onPdf;
  final VoidCallback? onReceipt;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final bool showReorder;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, Color color, VoidCallback? onTap, String tipKey) {
      return Tooltip(
        message: tipKey.tr(),
        child: Material(
          color: const Color(0x00000000),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            hoverColor: AdminUiColors.sidebarHoverBg,
            splashColor: AdminUiColors.primary.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(icon, size: 20, color: color),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onView != null)
          btn(Icons.visibility_outlined, const Color(0xFF2563EB), onView,
              'admin_ui.actions.view'),
        if (onEdit != null)
          btn(Icons.edit_outlined, const Color(0xFFF59E0B), onEdit,
              'admin_ui.actions.edit'),
        if (onDelete != null)
          btn(Icons.delete_outlined, const Color(0xFFEF4444), onDelete,
              'admin_ui.actions.delete'),
        if (onPdf != null)
          btn(Icons.picture_as_pdf_outlined, const Color(0xFF7C3AED), onPdf,
              'admin_ui.actions.pdf'),
        if (onReceipt != null)
          btn(Icons.receipt_long_outlined, const Color(0xFF0891B2), onReceipt,
              'admin_ui.actions.receipt'),
        if (showReorder) ...[
          if (onMoveUp != null)
            btn(Icons.arrow_upward, AdminUiColors.sectionLabel, onMoveUp,
                'admin_ui.actions.reorder'),
          if (onMoveDown != null)
            btn(Icons.arrow_downward, AdminUiColors.sectionLabel, onMoveDown,
                'admin_ui.actions.reorder'),
        ],
      ],
    );
  }
}

class AdminDataTable extends StatelessWidget {
  const AdminDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.searchHintKey,
    this.searchController,
    this.onSearchSubmitted,
    this.searchFieldWidth = 280,
    this.toolbarLeading,
    this.filterBar,
    this.totalCount,
    this.page = 1,
    this.pageSize = 10,
    this.onPageChanged,
    this.rowBackgroundColor,
    this.onRowTap,
  });

  final List<AdminDataColumn> columns;
  final List<Map<String, dynamic>> rows;

  /// Optional row tint (e.g. attendance heatmap).
  final Color? Function(int rowIndex, Map<String, dynamic> row)?
      rowBackgroundColor;
  final String? searchHintKey;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchSubmitted;

  /// Width of the search field when shown (default 280).
  final double searchFieldWidth;

  /// Optional left side of the toolbar row (e.g. primary actions).
  final Widget? toolbarLeading;
  final Widget? filterBar;
  final int? totalCount;
  final int page;
  final int pageSize;
  final ValueChanged<int>? onPageChanged;
  final void Function(int rowIndex, Map<String, dynamic> row)? onRowTap;

  @override
  Widget build(BuildContext context) {
    final total = totalCount ?? rows.length;
    final from = total == 0 ? 0 : (page - 1) * pageSize + 1;
    final to = (page * pageSize).clamp(0, total);
    final lastPage = (total / pageSize).ceil().clamp(1, 999999);

    return Container(
      decoration: BoxDecoration(
        color: AdminUiColors.bgCard,
        borderRadius: BorderRadius.circular(AdminUiRadius.lg),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.cardElevated,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (filterBar != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: filterBar!,
            ),
          if (searchHintKey != null && searchController != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  if (toolbarLeading != null) ...[
                    Expanded(child: toolbarLeading!),
                    const SizedBox(width: AdminUiSpacing.md),
                  ] else
                    const Spacer(),
                  SizedBox(
                    width: searchFieldWidth,
                    child: TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: searchHintKey!.tr(),
                        isDense: true,
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AdminUiColors.textSecondary,
                          size: 20,
                        ),
                        suffixIcon: IconButton(
                          tooltip: searchHintKey!.tr(),
                          icon: const Icon(Icons.search_rounded, size: 20),
                          color: AdminUiColors.primary,
                          style: IconButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => onSearchSubmitted
                              ?.call(searchController!.text.trim()),
                        ),
                        filled: true,
                        fillColor: AdminUiColors.surfaceMuted,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AdminUiRadius.md),
                          borderSide:
                              const BorderSide(color: AdminUiColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AdminUiRadius.md),
                          borderSide:
                              const BorderSide(color: AdminUiColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AdminUiRadius.md),
                          borderSide: const BorderSide(
                            color: AdminUiColors.primary,
                            width: 2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      onSubmitted: onSearchSubmitted,
                    ),
                  ),
                ],
              ),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: Table(
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    columnWidths: {
                      for (var i = 0; i < columns.length; i++)
                        i: columns[i].width != null
                            ? FixedColumnWidth(columns[i].width!)
                            : const FlexColumnWidth(),
                    },
                    children: [
                      TableRow(
                        decoration: const BoxDecoration(
                          color: AdminUiColors.tableHeader,
                        ),
                        children: [
                          for (final c in columns)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 15),
                              child: Text(
                                c.labelKey.tr(),
                                style: const TextStyle(
                                  color: AdminUiColors.tableHeaderText,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                        ],
                      ),
                      for (var r = 0; r < rows.length; r++)
                        TableRow(
                          decoration: BoxDecoration(
                            color: rowBackgroundColor?.call(r, rows[r]) ??
                                (r.isEven
                                    ? const Color(0xFFFFFFFF)
                                    : AdminUiColors.rowStripeOdd),
                            border: const Border(
                              bottom: BorderSide(color: AdminUiColors.border),
                            ),
                          ),
                          children: [
                            for (var c = 0; c < columns.length; c++)
                              _HoverCell(
                                onRowTap: onRowTap == null
                                    ? null
                                    : () => onRowTap!(r, rows[r]),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 13),
                                  child: columns[c]
                                      .cellBuilder(context, rows[r], r),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (onPageChanged != null && total > 0)
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AdminUiColors.border),
                ),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'admin_ui.table.showing'.tr(namedArgs: {
                          'from': '$from',
                          'to': '$to',
                          'total': '$total',
                        }),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AdminUiColors.sectionLabel,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'admin_ui.table.previous'.tr(),
                      onPressed:
                          page > 1 ? () => onPageChanged!(page - 1) : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                      style: IconButton.styleFrom(
                        foregroundColor: AdminUiColors.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color:
                            AdminUiColors.primaryLight.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(AdminUiRadius.sm),
                        border: Border.all(
                          color: AdminUiColors.border.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        '$page / $lastPage',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AdminUiColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'admin_ui.table.next'.tr(),
                      onPressed: page < lastPage
                          ? () => onPageChanged!(page + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                      style: IconButton.styleFrom(
                        foregroundColor: AdminUiColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HoverCell extends StatefulWidget {
  const _HoverCell({required this.child, this.onRowTap});
  final Widget child;
  final VoidCallback? onRowTap;

  @override
  State<_HoverCell> createState() => _HoverCellState();
}

class _HoverCellState extends State<_HoverCell> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: widget.onRowTap,
        child: AnimatedContainer(
          duration: AdminUiMotion.fast,
          curve: AdminUiMotion.emphasizedDecelerate,
          color: _hover ? AdminUiColors.rowHover : const Color(0x00000000),
          child: widget.child,
        ),
      ),
    );
  }
}
