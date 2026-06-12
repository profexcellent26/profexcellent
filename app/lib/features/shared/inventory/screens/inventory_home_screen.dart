import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/inventory/data/models/maintenance_request_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/stock_item_model.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';

class InventoryHomeScreen extends StatefulWidget {
  const InventoryHomeScreen({super.key});

  @override
  State<InventoryHomeScreen> createState() => _InventoryHomeScreenState();
}

class _InventoryHomeScreenState extends State<InventoryHomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<InventoryProvider>();
      prov.loadReport();
      prov.loadCategories();
      prov.loadLowStockItems();
      prov.loadMaintenanceRequests(refresh: true);
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<InventoryProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text('inventory.title'.tr()),
        bottom: TabBar(
          controller: _tab,
          tabs: [
            Tab(text: 'inventory.tabs.assets'.tr()),
            Tab(text: 'inventory.tabs.stock'.tr()),
            Tab(text: 'inventory.tabs.maintenance'.tr()),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _AssetsTab(prov: prov),
          _StockTab(prov: prov),
          _MaintenanceTab(prov: prov),
        ],
      ),
    );
  }
}

// ── Assets Tab ─────────────────────────────────────────────────────────────────

class _AssetsTab extends StatelessWidget {
  const _AssetsTab({required this.prov});
  final InventoryProvider prov;

  @override
  Widget build(BuildContext context) {
    final loading = prov.state == InventoryUiState.loading && prov.report == null;
    if (loading) {
      return const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem);
    }
    final report = prov.report;
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        prov.loadReport();
        prov.loadCategories();
      },
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _StatRow4(
            labels: [
              'assets.title'.tr(),
              'assets.status.in_use'.tr(),
              'assets.status.under_maintenance'.tr(),
              'assets.status.disposed'.tr(),
            ],
            values: [
              report?.totalAssets ?? 0,
              report?.assetsInUse ?? 0,
              report?.assetsUnderMaintenance ?? 0,
              report?.assetsDisposed ?? 0,
            ],
            colors: [
              AppColors.primary,
              AppColors.success,
              AppColors.warning,
              Colors.grey,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (report != null && report.conditionBreakdown.isNotEmpty)
            _ConditionDonut(breakdown: report.conditionBreakdown),
          const SizedBox(height: AppSpacing.md),
          if (prov.categories.isNotEmpty) ...[
            _SectionHeader(
              title: 'assets.title'.tr(),
              onViewAll: () =>
                  context.push('/school-admin/inventory/assets'),
            ),
            ...prov.categories.take(6).map((cat) => _CategoryRow(cat: cat)),
          ],
          const SizedBox(height: AppSpacing.md),
          if (report != null && report.recentlyAddedAssets.isNotEmpty) ...[
            _SectionHeader(
              title: 'assets.title'.tr(),
              onViewAll: () =>
                  context.push('/school-admin/inventory/assets'),
            ),
            ...report.recentlyAddedAssets
                .take(5)
                .map((a) => _RecentAssetRow(asset: a)),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

// ── Stock Tab ──────────────────────────────────────────────────────────────────

class _StockTab extends StatelessWidget {
  const _StockTab({required this.prov});
  final InventoryProvider prov;

  @override
  Widget build(BuildContext context) {
    final loading = prov.state == InventoryUiState.loading &&
        prov.stockItems.isEmpty;
    if (loading) {
      return const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem);
    }
    final report = prov.report;
    final lowCount = report?.lowStockCount ?? prov.lowStockItems.length;
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        prov.loadReport();
        prov.loadLowStockItems();
      },
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'stock.title'.tr(),
                  value: '${report?.totalStockValue != null ? report!.totalStockValue.toStringAsFixed(0) : "-"}',
                  icon: Icons.inventory_2_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _StatCard(
                  label: 'stock.value_total'.tr(),
                  value: report != null
                      ? '${report.totalStockValue.toStringAsFixed(2)}'
                      : '-',
                  icon: Icons.monetization_on_outlined,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _StatCard(
                  label: 'stock.low_stock_count'.tr(),
                  value: '$lowCount',
                  icon: Icons.warning_amber_outlined,
                  color: lowCount > 0 ? AppColors.error : AppColors.success,
                ),
              ),
            ],
          ),
          if (lowCount > 0) ...[
            const SizedBox(height: AppSpacing.md),
            _LowStockBanner(count: lowCount, items: prov.lowStockItems),
          ],
          const SizedBox(height: AppSpacing.md),
          _SectionHeader(
            title: 'stock.title'.tr(),
            onViewAll: () => context.push('/school-admin/inventory/stock'),
          ),
          if (prov.lowStockItems.isEmpty)
            ProfEmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'stock.empty.title'.tr(),
              subtitle: 'stock.empty.subtitle'.tr(),
            ),
          ...prov.lowStockItems.take(5).map((s) => _StockRow(item: s)),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

// ── Maintenance Tab ────────────────────────────────────────────────────────────

class _MaintenanceTab extends StatelessWidget {
  const _MaintenanceTab({required this.prov});
  final InventoryProvider prov;

  @override
  Widget build(BuildContext context) {
    final loading = prov.state == InventoryUiState.loading &&
        prov.maintenanceRequests.isEmpty;
    if (loading) {
      return const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem);
    }
    final requests = prov.maintenanceRequests;
    final pending = requests.where((r) => r.status == 'pending').length;
    final inProgress =
        requests.where((r) => r.status == 'in_progress').length;
    final completed =
        requests.where((r) => r.status == 'completed').length;

    final critical = requests.where((r) => r.priority == 'critical').length;
    final high = requests.where((r) => r.priority == 'high').length;
    final medium = requests.where((r) => r.priority == 'medium').length;
    final low = requests.where((r) => r.priority == 'low').length;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async =>
          prov.loadMaintenanceRequests(refresh: true),
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Row(
            children: [
              Expanded(
                  child: _StatCard(
                label: 'maintenance.status.pending'.tr(),
                value: '$pending',
                icon: Icons.pending_outlined,
                color: AppColors.warning,
              )),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                  child: _StatCard(
                label: 'maintenance.status.in_progress'.tr(),
                value: '$inProgress',
                icon: Icons.build_outlined,
                color: AppColors.primary,
              )),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                  child: _StatCard(
                label: 'maintenance.status.completed'.tr(),
                value: '$completed',
                icon: Icons.check_circle_outline,
                color: AppColors.success,
              )),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _PriorityChip(
                  label: 'maintenance.priority.critical'.tr(),
                  count: critical,
                  color: AppColors.error),
              const SizedBox(width: AppSpacing.xs),
              _PriorityChip(
                  label: 'maintenance.priority.high'.tr(),
                  count: high,
                  color: Colors.orange),
              const SizedBox(width: AppSpacing.xs),
              _PriorityChip(
                  label: 'maintenance.priority.medium'.tr(),
                  count: medium,
                  color: AppColors.warning),
              const SizedBox(width: AppSpacing.xs),
              _PriorityChip(
                  label: 'maintenance.priority.low'.tr(),
                  count: low,
                  color: AppColors.primary),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _SectionHeader(
            title: 'maintenance.title'.tr(),
            onViewAll: () =>
                context.push('/school-admin/inventory/maintenance'),
          ),
          if (requests.isEmpty)
            ProfEmptyState(
              icon: Icons.build_outlined,
              title: 'maintenance.empty.title'.tr(),
              subtitle: 'maintenance.empty.subtitle'.tr(),
            ),
          ...requests
              .where((r) => !r.isResolved)
              .take(5)
              .map((r) => _MaintenanceRow(req: r)),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

// ── Shared Widgets ─────────────────────────────────────────────────────────────

class _StatRow4 extends StatelessWidget {
  const _StatRow4({
    required this.labels,
    required this.values,
    required this.colors,
  });
  final List<String> labels;
  final List<int> values;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(4, (i) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : AppSpacing.xs),
            child: _StatCard(
              label: labels[i],
              value: '${values[i]}',
              color: colors[i],
              icon: Icons.circle,
            ),
          ),
        );
      }),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              value,
              style: AppTextStyles.forLocale(context,
                  color: color, size: 20, weight: FontWeight.w700),
            ),
            Text(
              label,
              style: AppTextStyles.forLocale(context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.6),
                  size: 10,
                  weight: FontWeight.w400),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _ConditionDonut extends StatefulWidget {
  const _ConditionDonut({required this.breakdown});
  final Map<String, int> breakdown;

  @override
  State<_ConditionDonut> createState() => _ConditionDonutState();
}

class _ConditionDonutState extends State<_ConditionDonut> {
  int? _touched;

  @override
  Widget build(BuildContext context) {
    final entries = widget.breakdown.entries.toList();
    final condColors = {
      'excellent': AppColors.success,
      'good': const Color(0xFF4CAF50),
      'fair': AppColors.warning,
      'needs_repair': Colors.orange,
      'damaged': AppColors.error,
      'disposed': Colors.grey,
    };
    final sections = entries.asMap().entries.map((e) {
      final idx = e.key;
      final entry = e.value;
      final isTouched = _touched == idx;
      return PieChartSectionData(
        color: condColors[entry.key] ?? Colors.blueGrey,
        value: entry.value.toDouble(),
        title: isTouched ? '${entry.value}' : '',
        radius: isTouched ? 60 : 50,
        titleStyle: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
      );
    }).toList();

    return ProfCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('assets.condition.excellent'.tr().split('.').first,
                style: AppTextStyles.forLocale(context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 14,
                    weight: FontWeight.w600)),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 160,
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            setState(() {
                              _touched = response
                                  ?.touchedSection?.touchedSectionIndex;
                            });
                          },
                        ),
                        borderData: FlBorderData(show: false),
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                        sections: sections,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: entries.map((e) {
                      final color =
                          condColors[e.key] ?? Colors.blueGrey;
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Text(
                              'assets.condition.${e.key}'.tr(),
                              style: AppTextStyles.forLocale(context,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  size: 11,
                  weight: FontWeight.w400),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '(${e.value})',
                              style: AppTextStyles.forLocale(context,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.5),
                                  size: 11,
                  weight: FontWeight.w400),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.onViewAll});
  final String title;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: AppTextStyles.forLocale(context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 15,
                  weight: FontWeight.w600)),
          if (onViewAll != null)
            TextButton(
              onPressed: onViewAll,
              child: Text('app.see_all'.tr(),
                  style: TextStyle(color: AppColors.primary, fontSize: 12)),
            ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.cat});
  final dynamic cat; // AssetCategoryModel

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: cat.color.withOpacity(0.15),
        child: Icon(Icons.inventory_2_outlined, color: cat.color, size: 18),
      ),
      title: Text(cat.name,
          style: AppTextStyles.forLocale(context,
              color: Theme.of(context).colorScheme.onSurface, size: 13,
                  weight: FontWeight.w400)),
      trailing: Text('${cat.assetCount}',
          style: AppTextStyles.forLocale(context,
              color: AppColors.primary,
              size: 13,
              weight: FontWeight.w700)),
    );
  }
}

class _RecentAssetRow extends StatelessWidget {
  const _RecentAssetRow({required this.asset});
  final dynamic asset;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: AppColors.primary.withOpacity(0.1),
        child: const Icon(Icons.devices_other_outlined,
            color: AppColors.primary, size: 18),
      ),
      title: Text(asset.name,
          style: AppTextStyles.forLocale(context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 13,
              weight: FontWeight.w600)),
      subtitle: Text(asset.assetCode ?? '',
          style: AppTextStyles.forLocale(context,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withOpacity(0.5),
              size: 11,
                  weight: FontWeight.w400)),
      trailing: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs, vertical: AppSpacing.xxs),
        decoration: BoxDecoration(
          color: asset.conditionColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: Text(
          'assets.condition.${asset.condition}'.tr(),
          style: TextStyle(
              color: asset.conditionColor,
              fontSize: 11,
              fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _LowStockBanner extends StatelessWidget {
  const _LowStockBanner({required this.count, required this.items});
  final int count;
  final List<StockItemModel> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: AppColors.error.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_outlined,
                  color: AppColors.error, size: 16),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'stock.low_stock_alert'.tr(),
                style: AppTextStyles.forLocale(context,
                    color: AppColors.error,
                    size: 13,
                    weight: FontWeight.w700),
              ),
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$count',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ...items.take(3).map((s) => Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                child: Row(
                  children: [
                    const Icon(Icons.circle,
                        size: 6, color: AppColors.error),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                        child: Text(s.name,
                            style: AppTextStyles.forLocale(context,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface,
                                size: 12,
                  weight: FontWeight.w400))),
                    Text(
                        '${s.currentQuantity.toStringAsFixed(0)} / ${s.minimumQuantity.toStringAsFixed(0)} ${s.unit}',
                        style: AppTextStyles.forLocale(context,
                            color: AppColors.error,
                            size: 11,
                            weight: FontWeight.w600)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _StockRow extends StatelessWidget {
  const _StockRow({required this.item});
  final StockItemModel item;

  @override
  Widget build(BuildContext context) {
    final pct = item.stockPercentage;
    final barColor = item.isLowStock
        ? AppColors.error
        : pct < 0.3
            ? AppColors.warning
            : AppColors.success;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(item.name,
          style: AppTextStyles.forLocale(context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 13,
              weight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.xxs),
          LinearProgressIndicator(
            value: pct,
            backgroundColor: barColor.withOpacity(0.15),
            color: barColor,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
              '${item.currentQuantity.toStringAsFixed(0)} / ${item.minimumQuantity.toStringAsFixed(0)} ${item.unit}',
              style: AppTextStyles.forLocale(context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.5),
                  size: 11,
                  weight: FontWeight.w400)),
        ],
      ),
      trailing: item.isLowStock
          ? Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('stock.low_stock_alert'.tr(),
                  style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 10,
                      fontWeight: FontWeight.bold)),
            )
          : null,
    );
  }
}

class _MaintenanceRow extends StatelessWidget {
  const _MaintenanceRow({required this.req});
  final MaintenanceRequestModel req;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: ProfCard(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: req.priorityColor.withOpacity(0.15),
            child: Icon(req.priorityIcon,
                color: req.priorityColor, size: 18),
          ),
          title: Text(req.assetName ?? 'maintenance.asset'.tr(),
              style: AppTextStyles.forLocale(context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 13,
                  weight: FontWeight.w600)),
          subtitle: Text(req.issueDescription,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.forLocale(context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.6),
                  size: 12,
                  weight: FontWeight.w400)),
          trailing: _StatusBadge(status: req.status, color: req.statusColor),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status, required this.color});
  final String status;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        'maintenance.status.$status'.tr(),
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _PriorityChip extends StatelessWidget {
  const _PriorityChip(
      {required this.label, required this.count, required this.color});
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppRadius.small),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w500)),
          const SizedBox(width: 4),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration:
                BoxDecoration(color: color, shape: BoxShape.circle),
            child: Text('$count',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
