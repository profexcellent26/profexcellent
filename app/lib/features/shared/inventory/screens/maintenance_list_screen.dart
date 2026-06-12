import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/inventory/data/models/maintenance_request_model.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';

class MaintenanceListScreen extends StatefulWidget {
  const MaintenanceListScreen({super.key});

  @override
  State<MaintenanceListScreen> createState() =>
      _MaintenanceListScreenState();
}

class _MaintenanceListScreenState extends State<MaintenanceListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  final _scrollCtrl = ScrollController();
  String? _priority;

  static const _tabs = ['', 'pending', 'in_progress', 'completed', 'cancelled'];
  static const _priorities = ['critical', 'high', 'medium', 'low'];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _tabs.length, vsync: this);
    _tab.addListener(_onTabChange);
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load(refresh: true);
    });
  }

  void _onTabChange() {
    if (_tab.indexIsChanging) {
      setState(() {});
      _load(refresh: true);
    }
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      final prov = context.read<InventoryProvider>();
      if (prov.hasMoreMaintenance &&
          prov.state != InventoryUiState.loading) {
        prov.loadMoreMaintenance(
          status: _tabs[_tab.index].isEmpty ? null : _tabs[_tab.index],
          priority: _priority,
        );
      }
    }
  }

  void _load({bool refresh = false}) {
    final status =
        _tabs[_tab.index].isEmpty ? null : _tabs[_tab.index];
    context.read<InventoryProvider>().loadMaintenanceRequests(
          status: status,
          priority: _priority,
          refresh: refresh,
        );
  }

  @override
  void dispose() {
    _tab.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<InventoryProvider>();
    final loading = prov.state == InventoryUiState.loading &&
        prov.maintenanceRequests.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text('maintenance.title'.tr()),
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          tabs: [
            Tab(text: 'app.all'.tr()),
            Tab(text: 'maintenance.status.pending'.tr()),
            Tab(text: 'maintenance.status.in_progress'.tr()),
            Tab(text: 'maintenance.status.completed'.tr()),
            Tab(text: 'maintenance.status.cancelled'.tr()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            context.push('/school-admin/inventory/maintenance/new'),
        icon: const Icon(Icons.add),
        label: Text('maintenance.new_request'.tr()),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _PriorityFilter(
            selected: _priority,
            priorities: _priorities,
            onSelect: (p) {
              setState(() => _priority = p);
              _load(refresh: true);
            },
          ),
          Expanded(
            child: loading
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem)
                : prov.maintenanceRequests.isEmpty
                    ? ProfEmptyState(
                        icon: Icons.build_outlined,
                        title: 'maintenance.empty.title'.tr(),
                        subtitle: 'maintenance.empty.subtitle'.tr(),
                      )
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () async => _load(refresh: true),
                        child: ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          itemCount:
                              prov.maintenanceRequests.length +
                                  (prov.hasMoreMaintenance ? 1 : 0),
                          itemBuilder: (_, i) {
                            if (i == prov.maintenanceRequests.length) {
                              return const Padding(
                                padding: EdgeInsets.all(AppSpacing.md),
                                child: Center(
                                    child: CircularProgressIndicator()),
                              );
                            }
                            return _MaintenanceCard(
                                req: prov.maintenanceRequests[i]);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _PriorityFilter extends StatelessWidget {
  const _PriorityFilter({
    required this.selected,
    required this.priorities,
    required this.onSelect,
  });
  final String? selected;
  final List<String> priorities;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = {
      'critical': AppColors.error,
      'high': Colors.orange,
      'medium': AppColors.warning,
      'low': AppColors.primary,
    };

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: GestureDetector(
              onTap: () => onSelect(null),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
                decoration: BoxDecoration(
                  color: selected == null
                      ? AppColors.primary.withOpacity(0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: selected == null
                          ? AppColors.primary
                          : Colors.grey.withOpacity(0.3)),
                ),
                child: Text('app.all'.tr(),
                    style: TextStyle(
                        color: selected == null
                            ? AppColors.primary
                            : Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.6),
                        fontSize: 12)),
              ),
            ),
          ),
          ...priorities.map((p) {
            final color = colors[p] ?? Colors.grey;
            final isSelected = selected == p;
            return Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: GestureDetector(
                onTap: () => onSelect(isSelected ? null : p),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xxs),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? color.withOpacity(0.15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: isSelected
                            ? color
                            : Colors.grey.withOpacity(0.3)),
                  ),
                  child: Text('maintenance.priority.$p'.tr(),
                      style: TextStyle(
                          color: isSelected
                              ? color
                              : Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.6),
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal)),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _MaintenanceCard extends StatelessWidget {
  const _MaintenanceCard({required this.req});
  final MaintenanceRequestModel req;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ProfCard(
        onTap: () => context.push(
            '/school-admin/inventory/maintenance/${req.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: req.priorityColor.withOpacity(0.15),
                    child: Icon(req.priorityIcon,
                        color: req.priorityColor, size: 16),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          req.assetName ?? 'maintenance.asset'.tr(),
                          style: AppTextStyles.forLocale(context,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 13,
                              weight: FontWeight.w600),
                        ),
                        if (req.assetCode != null)
                          Text(req.assetCode!,
                              style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 10,
                                  color: Colors.grey)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _Badge(
                          label: 'maintenance.priority.${req.priority}'.tr(),
                          color: req.priorityColor),
                      const SizedBox(height: AppSpacing.xxs),
                      _Badge(
                          label:
                              'maintenance.status.${req.status}'.tr(),
                          color: req.statusColor),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                req.issueDescription,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.forLocale(context,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.6),
                    size: 12,
                  weight: FontWeight.w400),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  if (req.requestedByName != null) ...[
                    const Icon(Icons.person_outline,
                        size: 12, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(req.requestedByName!,
                        style: AppTextStyles.forLocale(context,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.4),
                            size: 11,
                  weight: FontWeight.w400)),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  if (req.requestedAt != null) ...[
                    const Icon(Icons.calendar_today_outlined,
                        size: 12, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(fmt.format(req.requestedAt!),
                        style: AppTextStyles.forLocale(context,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.4),
                            size: 11,
                  weight: FontWeight.w400)),
                  ],
                  const Spacer(),
                  if (req.estimatedCost != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${req.estimatedCost!.toStringAsFixed(0)} MAD',
                        style: const TextStyle(
                            color: AppColors.warning,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
              if (req.status == 'in_progress') ...[
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => context.push(
                        '/school-admin/inventory/maintenance/${req.id}?resolve=1'),
                    child: Text('maintenance.resolve'.tr()),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}
