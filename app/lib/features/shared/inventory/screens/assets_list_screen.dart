import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/inventory/data/models/asset_category_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/asset_model.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';

class AssetsListScreen extends StatefulWidget {
  const AssetsListScreen({super.key});

  @override
  State<AssetsListScreen> createState() => _AssetsListScreenState();
}

class _AssetsListScreenState extends State<AssetsListScreen> {
  final _scrollCtrl = ScrollController();
  String _search = '';
  String? _categoryId;
  String? _condition;

  static const _conditions = [
    null,
    'excellent',
    'good',
    'fair',
    'needs_repair',
    'damaged',
    'disposed',
  ];

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<InventoryProvider>();
      prov.loadCategories();
      prov.loadAssets(refresh: true);
    });
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      final prov = context.read<InventoryProvider>();
      if (prov.hasMoreAssets &&
          prov.state != InventoryUiState.loading) {
        prov.loadMoreAssets(
          categoryId: _categoryId,
          condition: _condition,
          search: _search,
        );
      }
    }
  }

  void _refresh() {
    context.read<InventoryProvider>().loadAssets(
          categoryId: _categoryId,
          condition: _condition,
          search: _search,
          refresh: true,
        );
  }

  Future<void> _openQrScanner() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => const _QrScannerSheet(),
    );
    if (result != null && mounted) {
      final prov = context.read<InventoryProvider>();
      final asset = await prov.loadAssetByQr(result);
      if (asset != null && mounted) {
        context.push('/school-admin/inventory/assets/${asset.id}');
      } else if (mounted) {
        ProfSnackbar.show(context, variant: ProfSnackbarVariant.error, message: 'assets.qr.scan'.tr());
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
    final loading =
        prov.state == InventoryUiState.loading && prov.assets.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text('assets.title'.tr()),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner_outlined),
            tooltip: 'assets.qr.scan'.tr(),
            onPressed: _openQrScanner,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            context.push('/school-admin/inventory/assets/new'),
        icon: const Icon(Icons.add),
        label: Text('assets.add'.tr()),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
            child: ProfSearchBar(
              hint: 'assets.search'.tr(),
              onChanged: (v) {
                setState(() => _search = v);
                _refresh();
              },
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
          _ConditionChips(
            conditions: _conditions,
            selected: _condition,
            onSelect: (c) {
              setState(() => _condition = c);
              _refresh();
            },
          ),
          Expanded(
            child: loading
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem)
                : prov.assets.isEmpty
                    ? ProfEmptyState(
                        icon: Icons.devices_other_outlined,
                        title: 'assets.empty.title'.tr(),
                        subtitle: 'assets.empty.subtitle'.tr(),
                      )
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () async => _refresh(),
                        child: ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          itemCount: prov.assets.length +
                              (prov.hasMoreAssets ? 1 : 0),
                          itemBuilder: (_, i) {
                            if (i == prov.assets.length) {
                              return const Padding(
                                padding:
                                    EdgeInsets.all(AppSpacing.md),
                                child: Center(
                                    child: CircularProgressIndicator()),
                              );
                            }
                            return _AssetCard(asset: prov.assets[i]);
                          },
                        ),
                      ),
          ),
        ],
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
  final List<AssetCategoryModel> categories;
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

class _ConditionChips extends StatelessWidget {
  const _ConditionChips({
    required this.conditions,
    required this.selected,
    required this.onSelect,
  });
  final List<String?> conditions;
  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        children: conditions.map((c) {
          final label = c == null
              ? 'app.all'.tr()
              : 'assets.condition.$c'.tr();
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: FilterChip(
              label: Text(label, style: const TextStyle(fontSize: 11)),
              selected: selected == c,
              onSelected: (_) => onSelect(c),
              selectedColor: AppColors.primary.withOpacity(0.15),
              checkmarkColor: AppColors.primary,
              labelStyle: TextStyle(
                color: selected == c
                    ? AppColors.primary
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });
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
                  fontWeight:
                      selected ? FontWeight.w600 : FontWeight.normal)),
        ),
      ),
    );
  }
}

class _AssetCard extends StatelessWidget {
  const _AssetCard({required this.asset});
  final AssetModel asset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ProfCard(
        onTap: () => context
            .push('/school-admin/inventory/assets/${asset.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              _AssetPhoto(photoUrl: asset.photoUrl),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (asset.assetCode != null)
                      Text(
                        asset.assetCode!,
                        style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            color: Colors.grey),
                      ),
                    Text(asset.name,
                        style: AppTextStyles.forLocale(context,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 13,
                            weight: FontWeight.w600)),
                    if (asset.brand != null || asset.model != null)
                      Text(
                        [asset.brand, asset.model]
                            .where((e) => e != null)
                            .join(' · '),
                        style: AppTextStyles.forLocale(context,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.5),
                            size: 11,
                  weight: FontWeight.w400),
                      ),
                    if (asset.locationRoom != null ||
                        asset.locationBuilding != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 12, color: Colors.grey),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              [asset.locationRoom, asset.locationBuilding]
                                  .where((e) => e != null)
                                  .join(', '),
                              style: AppTextStyles.forLocale(context,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.4),
                                  size: 11,
                  weight: FontWeight.w400),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (asset.assignedToName != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          asset.assignedToName!,
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _ConditionBadge(asset: asset),
                  const SizedBox(height: AppSpacing.xxs),
                  _StatusBadge(asset: asset),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssetPhoto extends StatelessWidget {
  const _AssetPhoto({this.photoUrl});
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    if (photoUrl != null && photoUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        child: CachedNetworkImage(
          imageUrl: photoUrl!,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(
            width: 56,
            height: 56,
            color: AppColors.primary.withOpacity(0.1),
            child: const Icon(Icons.devices_other_outlined,
                color: AppColors.primary),
          ),
          errorWidget: (_, __, ___) => _PlaceholderIcon(),
        ),
      );
    }
    return _PlaceholderIcon();
  }
}

class _PlaceholderIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: const Icon(Icons.devices_other_outlined,
          color: AppColors.primary, size: 28),
    );
  }
}

class _ConditionBadge extends StatelessWidget {
  const _ConditionBadge({required this.asset});
  final AssetModel asset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: asset.conditionColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        'assets.condition.${asset.condition}'.tr(),
        style: TextStyle(
            color: asset.conditionColor,
            fontSize: 10,
            fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.asset});
  final AssetModel asset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: asset.statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        'assets.status.${asset.status}'.tr(),
        style: TextStyle(
            color: asset.statusColor,
            fontSize: 10,
            fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _QrScannerSheet extends StatelessWidget {
  const _QrScannerSheet();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      child: MobileScanner(
        onDetect: (capture) {
          final code = capture.barcodes.firstOrNull?.rawValue;
          if (code != null) Navigator.pop(context, code);
        },
      ),
    );
  }
}
