import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/inventory/data/models/stock_transaction_model.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';

class StockItemDetailScreen extends StatefulWidget {
  const StockItemDetailScreen({super.key, required this.itemId});
  final String itemId;

  @override
  State<StockItemDetailScreen> createState() => _StockItemDetailScreenState();
}

class _StockItemDetailScreenState extends State<StockItemDetailScreen> {
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<InventoryProvider>();
      prov.loadStockById(widget.itemId);
      prov.loadStockHistory(widget.itemId, refresh: true);
    });
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      final prov = context.read<InventoryProvider>();
      if (prov.hasMoreHistory &&
          prov.state != InventoryUiState.loading) {
        prov.loadStockHistory(widget.itemId);
      }
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<InventoryProvider>();
    final item = prov.selectedStockItem;
    final loading =
        prov.state == InventoryUiState.loading && item == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(item?.name ?? 'stock.title'.tr()),
        actions: [
          if (item != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context
                  .push('/school-admin/inventory/stock/${item.id}/edit'),
            ),
        ],
      ),
      body: loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.card)
          : item == null
              ? ProfEmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'stock.empty.title'.tr(),
                  subtitle: 'stock.empty.subtitle'.tr(),
                )
              : CustomScrollView(
                  controller: _scrollCtrl,
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (item.itemCode != null)
                              Text(item.itemCode!,
                                  style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                      color: Colors.grey)),
                            Text(item.name,
                                style: AppTextStyles.forLocale(context,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                    size: 22,
                                    weight: FontWeight.w700)),
                            Text('${item.unit}',
                                style: AppTextStyles.forLocale(context,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withOpacity(0.5),
                                    size: 13,
                  weight: FontWeight.w400)),
                            const SizedBox(height: AppSpacing.md),
                            _QuantityDisplay(item: item),
                            const SizedBox(height: AppSpacing.md),
                            _InfoCard(item: item),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    icon: const Icon(
                                        Icons.add_circle_outline,
                                        color: AppColors.success),
                                    label: Text(
                                        'stock.transaction.in'.tr(),
                                        style: const TextStyle(
                                            color: AppColors.success)),
                                    style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                            color: AppColors.success)),
                                    onPressed: () =>
                                        context.push(
                                            '/school-admin/inventory/stock/${item.id}/transaction?type=in'),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    icon: const Icon(
                                        Icons.remove_circle_outline,
                                        color: AppColors.error),
                                    label: Text(
                                        'stock.transaction.out'.tr(),
                                        style: const TextStyle(
                                            color: AppColors.error)),
                                    style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                            color: AppColors.error)),
                                    onPressed: () =>
                                        context.push(
                                            '/school-admin/inventory/stock/${item.id}/transaction?type=out'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text('stock.transaction.title'.tr(),
                                style: AppTextStyles.forLocale(context,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                    size: 15,
                                    weight: FontWeight.w600)),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                        ),
                      ),
                    ),
                    if (prov.stockHistory.isEmpty)
                      SliverToBoxAdapter(
                        child: ProfEmptyState(
                          icon: Icons.history,
                          title: 'stock.empty.title'.tr(),
                          subtitle: 'stock.empty.subtitle'.tr(),
                        ),
                      )
                    else
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, i) {
                            if (i == prov.stockHistory.length) {
                              return const Padding(
                                padding: EdgeInsets.all(AppSpacing.md),
                                child: Center(
                                    child: CircularProgressIndicator()),
                              );
                            }
                            return _TransactionTile(
                                tx: prov.stockHistory[i]);
                          },
                          childCount: prov.stockHistory.length +
                              (prov.hasMoreHistory ? 1 : 0),
                        ),
                      ),
                  ],
                ),
    );
  }
}

class _QuantityDisplay extends StatelessWidget {
  const _QuantityDisplay({required this.item});
  final dynamic item;

  @override
  Widget build(BuildContext context) {
    final pct = item.stockPercentage as double;
    final barColor = item.isLowStock as bool
        ? AppColors.error
        : pct < 0.3
            ? AppColors.warning
            : AppColors.success;

    return ProfCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.currentQuantity.toStringAsFixed(0),
                  style: AppTextStyles.forLocale(context,
                      color: barColor, size: 48, weight: FontWeight.w700),
                ),
                const SizedBox(width: AppSpacing.xs),
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(item.unit,
                      style: AppTextStyles.forLocale(context,
                          color: barColor.withOpacity(0.7), size: 16,
                  weight: FontWeight.w400)),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 8,
                backgroundColor: barColor.withOpacity(0.15),
                color: barColor,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${'stock.quantity_minimum'.tr()}: ${item.minimumQuantity.toStringAsFixed(0)}',
              style: AppTextStyles.forLocale(context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.5),
                  size: 12,
                  weight: FontWeight.w400),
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
                        color: AppColors.error, size: 14),
                    const SizedBox(width: 4),
                    Text('stock.low_stock_alert'.tr(),
                        style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.item});
  final dynamic item;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            if (item.unitPrice != null)
              _Row('stock.unit_price'.tr(),
                  '${item.unitPrice!.toStringAsFixed(2)} MAD'),
            if (item.supplier != null)
              _Row('assets.supplier'.tr(), item.supplier!),
            if (item.locationShelf != null)
              _Row('stock.shelf'.tr(), item.locationShelf!),
            if (item.reorderQuantity > 0)
              _Row('stock.quantity_reorder'.tr(),
                  '${item.reorderQuantity.toStringAsFixed(0)} ${item.unit}'),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
              flex: 2,
              child: Text(label,
                  style: AppTextStyles.forLocale(context,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.5),
                      size: 12,
                  weight: FontWeight.w400))),
          Expanded(
              flex: 3,
              child: Text(value,
                  style: AppTextStyles.forLocale(context,
                      color: Theme.of(context).colorScheme.onSurface,
                      size: 13,
                      weight: FontWeight.w500))),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.tx});
  final StockTransactionModel tx;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    final isIn = tx.isIncoming;
    final color = isIn ? AppColors.success : AppColors.error;
    final sign = isIn ? '+' : '-';

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      child: ProfCard(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: color.withOpacity(0.1),
            child: Icon(
              isIn ? Icons.arrow_upward : Icons.arrow_downward,
              color: color,
              size: 18,
            ),
          ),
          title: Row(
            children: [
              Text(
                '$sign${tx.quantity.toStringAsFixed(0)}',
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '→ ${tx.quantityAfter.toStringAsFixed(0)}',
                style: AppTextStyles.forLocale(context,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.6),
                    size: 13,
                  weight: FontWeight.w400),
              ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (tx.reason != null && tx.reason!.isNotEmpty)
                Text(tx.reason!,
                    style: AppTextStyles.forLocale(context,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.6),
                        size: 12,
                  weight: FontWeight.w400)),
              if (tx.performedByName != null)
                Text(tx.performedByName!,
                    style: AppTextStyles.forLocale(context,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.4),
                        size: 11,
                  weight: FontWeight.w400)),
            ],
          ),
          trailing: Text(fmt.format(tx.transactionDate),
              style: AppTextStyles.forLocale(context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.4),
                  size: 11,
                  weight: FontWeight.w400)),
        ),
      ),
    );
  }
}
