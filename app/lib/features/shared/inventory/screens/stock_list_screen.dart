import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/inventory/data/models/stock_item_model.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';

class StockListScreen extends StatefulWidget {
  const StockListScreen({super.key});

  @override
  State<StockListScreen> createState() => _StockListScreenState();
}

class _StockListScreenState extends State<StockListScreen> {
  final _scrollCtrl = ScrollController();
  String _search = '';
  String? _categoryId;
  bool _lowStockOnly = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<InventoryProvider>();
      prov.loadCategories();
      prov.loadStockItems(refresh: true);
    });
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      final prov = context.read<InventoryProvider>();
      if (prov.hasMoreStock && prov.state != InventoryUiState.loading) {
        prov.loadMoreStock(
          categoryId: _categoryId,
          lowStock: _lowStockOnly ? true : null,
          search: _search,
        );
      }
    }
  }

  void _refresh() {
    context.read<InventoryProvider>().loadStockItems(
          categoryId: _categoryId,
          lowStock: _lowStockOnly ? true : null,
          search: _search,
          refresh: true,
        );
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<InventoryProvider>();
    final loading =
        prov.state == InventoryUiState.loading && prov.stockItems.isEmpty;
    final lowCount = prov.stockItems.where((s) => s.isLowStock).length;

    return Scaffold(
      appBar: AppBar(title: Text('stock.title'.tr())),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            context.push('/school-admin/inventory/stock/new'),
        icon: const Icon(Icons.add),
        label: Text('stock.add'.tr()),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
            child: ProfSearchBar(
              hint: 'stock.search'.tr(),
              onChanged: (v) {
                setState(() => _search = v);
                _refresh();
              },
            ),
          ),
          if (lowCount > 0)
            GestureDetector(
              onTap: () {
                setState(() => _lowStockOnly = !_lowStockOnly);
                _refresh();
              },
              child: Container(
                margin: const EdgeInsets.fromLTRB(
                    AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.08),
                  borderRadius:
                      BorderRadius.circular(AppRadius.medium),
                  border:
                      Border.all(color: AppColors.error.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_outlined,
                        color: AppColors.error, size: 16),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        '$lowCount ${'stock.low_stock_alert'.tr()}',
                        style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (_lowStockOnly)
                      Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('app.filter_active'.tr(),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ),
            ),
          _CategoryChips(
            categories: prov.categories,
            selected: _categoryId,
            onSelect: (id) {
              setState(() => _categoryId = id);
              _refresh();
            },
          ),
          Expanded(
            child: loading
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem)
                : prov.stockItems.isEmpty
                    ? ProfEmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: 'stock.empty.title'.tr(),
                        subtitle: 'stock.empty.subtitle'.tr(),
                      )
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () async => _refresh(),
                        child: ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          itemCount: prov.stockItems.length +
                              (prov.hasMoreStock ? 1 : 0),
                          itemBuilder: (_, i) {
                            if (i == prov.stockItems.length) {
                              return const Padding(
                                padding: EdgeInsets.all(AppSpacing.md),
                                child: Center(
                                    child: CircularProgressIndicator()),
                              );
                            }
                            return _StockCard(
                                item: prov.stockItems[i]);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _StockCard extends StatelessWidget {
  const _StockCard({required this.item});
  final StockItemModel item;

  @override
  Widget build(BuildContext context) {
    final pct = item.stockPercentage;
    final barColor = item.isLowStock
        ? AppColors.error
        : pct < 0.3
            ? AppColors.warning
            : AppColors.success;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ProfCard(
        onTap: () =>
            context.push('/school-admin/inventory/stock/${item.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.itemCode != null)
                          Text(item.itemCode!,
                              style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 10,
                                  color: Colors.grey)),
                        Text(item.name,
                            style: AppTextStyles.forLocale(context,
                                color:
                                    Theme.of(context).colorScheme.onSurface,
                                size: 14,
                                weight: FontWeight.w600)),
                        Text(item.unit,
                            style: AppTextStyles.forLocale(context,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.5),
                                size: 11,
                  weight: FontWeight.w400)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (item.unitPrice != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${item.unitPrice!.toStringAsFixed(2)} MAD',
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.xxs),
                      GestureDetector(
                        onTap: () => _showQuickTransaction(context, item),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.add,
                              color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 8,
                  backgroundColor: barColor.withOpacity(0.15),
                  color: barColor,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${item.currentQuantity.toStringAsFixed(0)} / ${item.minimumQuantity.toStringAsFixed(0)} ${item.unit}',
                    style: AppTextStyles.forLocale(context,
                        color: barColor,
                        size: 12,
                        weight: FontWeight.w600),
                  ),
                  if (item.locationShelf != null)
                    Text(
                      item.locationShelf!,
                      style: AppTextStyles.forLocale(context,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.4),
                          size: 11,
                  weight: FontWeight.w400),
                    ),
                ],
              ),
              if (item.isLowStock) ...[
                const SizedBox(height: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.warning_amber_outlined,
                          color: AppColors.error, size: 12),
                      const SizedBox(width: 4),
                      Text('stock.low_stock_alert'.tr(),
                          style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showQuickTransaction(BuildContext context, StockItemModel item) {
    String type = 'in';
    final qtyCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md,
            AppSpacing.md, MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.md),
        child: StatefulBuilder(
          builder: (ctx2, setS) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.name,
                  style: AppTextStyles.forLocale(ctx2,
                      color: Theme.of(ctx2).colorScheme.onSurface,
                      size: 16,
                      weight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.md),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                      value: 'in',
                      label: Text('stock.transaction.in'.tr()),
                      icon: const Icon(Icons.add)),
                  ButtonSegment(
                      value: 'out',
                      label: Text('stock.transaction.out'.tr()),
                      icon: const Icon(Icons.remove)),
                ],
                selected: {type},
                onSelectionChanged: (s) => setS(() => type = s.first),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'stock.quantity_current'.tr(),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final qty = double.tryParse(qtyCtrl.text);
                    if (qty == null || qty <= 0) return;
                    Navigator.pop(ctx);
                    final prov = context.read<InventoryProvider>();
                    final ok = await prov.recordTransaction(item.id, {
                      'type': type,
                      'quantity': qty,
                      'reason': 'Quick $type',
                      'transaction_date': DateTime.now()
                          .toIso8601String()
                          .split('T')
                          .first,
                    });
                    if (ok && context.mounted) {
                      ProfSnackbar.show(context, variant: ProfSnackbarVariant.success,
                          message: 'stock.transaction.success'.tr());
                    }
                  },
                  child: Text('app.confirm'.tr()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selected,
    required this.onSelect,
  });
  final List categories;
  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        children: [
          _Chip(
              label: 'app.all'.tr(),
              selected: selected == null,
              color: AppColors.primary,
              onTap: () => onSelect(null)),
          ...categories.map((c) => _Chip(
                label: c.name,
                selected: selected == c.id,
                color: c.color,
                onTap: () => onSelect(c.id),
              )),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(
      {required this.label,
      required this.selected,
      required this.color,
      required this.onTap});
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
          decoration: BoxDecoration(
            color: selected ? color.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected ? color : Colors.grey.withOpacity(0.3)),
          ),
          child: Text(label,
              style: TextStyle(
                  color: selected
                      ? color
                      : Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.6),
                  fontSize: 12,
                  fontWeight: selected
                      ? FontWeight.w600
                      : FontWeight.normal)),
        ),
      ),
    );
  }
}
