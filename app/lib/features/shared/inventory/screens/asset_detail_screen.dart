import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/inventory/data/models/asset_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/maintenance_request_model.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';

class AssetDetailScreen extends StatefulWidget {
  const AssetDetailScreen({super.key, required this.assetId});
  final String assetId;

  @override
  State<AssetDetailScreen> createState() => _AssetDetailScreenState();
}

class _AssetDetailScreenState extends State<AssetDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InventoryProvider>().loadAssetById(widget.assetId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<InventoryProvider>();
    final loading = prov.state == InventoryUiState.loading &&
        (prov.selectedAsset == null ||
            prov.selectedAsset!.id != widget.assetId);

    return Scaffold(
      body: loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.card)
          : prov.selectedAsset == null
              ? _ErrorView()
              : _AssetBody(
                  asset: prov.selectedAsset!,
                  maintenance: prov.maintenanceRequests
                      .where((r) =>
                          r.assetId == widget.assetId)
                      .take(3)
                      .toList(),
                ),
      floatingActionButton: prov.selectedAsset != null
          ? FloatingActionButton(
              onPressed: () => context.push(
                '/school-admin/inventory/assets/${widget.assetId}/edit',
              ),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              child: const Icon(Icons.edit_outlined),
            )
          : null,
    );
  }
}

class _ErrorView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline,
              color: AppColors.error, size: 48),
          const SizedBox(height: AppSpacing.md),
          Text('app.error.generic'.tr()),
        ],
      ),
    );
  }
}

class _AssetBody extends StatelessWidget {
  const _AssetBody({required this.asset, required this.maintenance});
  final AssetModel asset;
  final List<MaintenanceRequestModel> maintenance;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 220,
          pinned: true,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(
              asset.name,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(blurRadius: 6, color: Colors.black54)]),
            ),
            background: Stack(
              fit: StackFit.expand,
              children: [
                asset.photoUrl != null && asset.photoUrl!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: asset.photoUrl!,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(
                          color: AppColors.primary.withOpacity(0.15),
                          child: const Icon(Icons.devices_other_outlined,
                              size: 60, color: AppColors.primary),
                        ),
                      )
                    : Container(
                        color: AppColors.primary.withOpacity(0.1),
                        child: const Icon(Icons.devices_other_outlined,
                            size: 60, color: AppColors.primary),
                      ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 80,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withOpacity(0.6),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.md),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  _Badge(
                      label: 'assets.condition.${asset.condition}'.tr(),
                      color: asset.conditionColor),
                  const SizedBox(width: AppSpacing.xs),
                  _Badge(
                      label: 'assets.status.${asset.status}'.tr(),
                      color: asset.statusColor),
                  if (asset.assetCode != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.1),
                        borderRadius:
                            BorderRadius.circular(AppRadius.small),
                      ),
                      child: Text(
                        asset.assetCode!,
                        style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            color: Colors.grey),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _InfoCard(
                title: 'assets.code'.tr(),
                rows: [
                  if (asset.assetCode != null)
                    _Row('assets.code'.tr(), asset.assetCode!),
                  if (asset.serialNumber != null)
                    _Row('assets.serial'.tr(), asset.serialNumber!),
                  if (asset.brand != null)
                    _Row('assets.brand'.tr(), asset.brand!),
                  if (asset.model != null)
                    _Row('assets.model'.tr(), asset.model!),
                  if (asset.categoryName != null)
                    _Row('assets.title'.tr(), asset.categoryName!),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              _InfoCard(
                title: 'assets.location'.tr(),
                rows: [
                  if (asset.locationRoom != null)
                    _Row('assets.location.room'.tr(), asset.locationRoom!),
                  if (asset.locationBuilding != null)
                    _Row('assets.location.building'.tr(),
                        asset.locationBuilding!),
                  _Row(
                      'assets.assigned_to'.tr(),
                      asset.assignedToName ??
                          asset.assignedToRoom ??
                          'assets.unassigned'.tr()),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (asset.purchasePrice != null ||
                  asset.currentValue != null ||
                  asset.purchaseDate != null ||
                  asset.supplier != null)
                _InfoCard(
                  title: 'assets.purchase_price'.tr(),
                  rows: [
                    if (asset.purchasePrice != null)
                      _Row('assets.purchase_price'.tr(),
                          '${asset.purchasePrice!.toStringAsFixed(2)} MAD'),
                    if (asset.currentValue != null)
                      _Row('assets.current_value'.tr(),
                          '${asset.currentValue!.toStringAsFixed(2)} MAD'),
                    if (asset.purchaseDate != null)
                      _Row('assets.purchase_date'.tr(),
                          fmt.format(asset.purchaseDate!)),
                    if (asset.supplier != null)
                      _Row('assets.supplier'.tr(), asset.supplier!),
                  ],
                ),
              const SizedBox(height: AppSpacing.sm),
              _WarrantyCard(asset: asset),
              const SizedBox(height: AppSpacing.md),
              _ActionButtons(asset: asset),
              const SizedBox(height: AppSpacing.md),
              if (maintenance.isNotEmpty)
                _MaintenanceHistory(requests: maintenance),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                icon: const Icon(Icons.qr_code),
                label: Text('assets.qr.show'.tr()),
                onPressed: () => _showQrSheet(context, asset),
              ),
              const SizedBox(height: AppSpacing.huge),
            ]),
          ),
        ),
      ],
    );
  }

  void _showQrSheet(BuildContext context, AssetModel asset) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(asset.name,
                style: AppTextStyles.forLocale(context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 16,
                    weight: FontWeight.w700)),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.medium),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 12)
                ],
              ),
              child: const Icon(Icons.qr_code,
                  size: 120, color: Colors.black87),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(asset.qrCode ?? asset.assetCode ?? '',
                style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: Colors.grey)),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.rows});
  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return ProfCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: AppTextStyles.forLocale(context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 14,
                    weight: FontWeight.w600)),
            const Divider(height: AppSpacing.lg),
            ...rows,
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
                  weight: FontWeight.w400)),
          ),
          Expanded(
            flex: 3,
            child: Text(value,
                style: AppTextStyles.forLocale(context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 13,
                    weight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

class _WarrantyCard extends StatelessWidget {
  const _WarrantyCard({required this.asset});
  final AssetModel asset;

  @override
  Widget build(BuildContext context) {
    if (asset.warrantyExpiresAt == null) return const SizedBox.shrink();
    final expired = asset.isWarrantyExpired;
    final days = asset.warrantyDaysRemaining;
    final fmt = DateFormat('dd/MM/yyyy');
    return ProfCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(
              expired ? Icons.gpp_bad_outlined : Icons.verified_user_outlined,
              color: expired ? AppColors.error : AppColors.success,
              size: 28,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('assets.warranty'.tr(),
                      style: AppTextStyles.forLocale(context,
                          color: Theme.of(context).colorScheme.onSurface,
                          size: 13,
                          weight: FontWeight.w600)),
                  Text(fmt.format(asset.warrantyExpiresAt!),
                      style: AppTextStyles.forLocale(context,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.5),
                          size: 12,
                  weight: FontWeight.w400)),
                ],
              ),
            ),
            if (expired)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs, vertical: AppSpacing.xxs),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Text('assets.warranty_expired'.tr(),
                    style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              )
            else
              Text(
                '$days jours',
                style: const TextStyle(
                    color: AppColors.success,
                    fontSize: 12,
                    fontWeight: FontWeight.w600),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({required this.asset});
  final AssetModel asset;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.person_add_outlined, size: 16),
          label: Text('assets.assign.title'.tr()),
          onPressed: () => _showAssignDialog(context),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.tune_outlined, size: 16),
          label: Text('assets.condition.excellent'.tr().split('.').first),
          onPressed: () => _showConditionDialog(context),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.build_outlined, size: 16),
          label: Text('maintenance.new_request'.tr()),
          onPressed: () => context.push(
              '/school-admin/inventory/maintenance/new?asset_id=${asset.id}'),
        ),
      ],
    );
  }

  void _showAssignDialog(BuildContext context) {
    final roomCtrl = TextEditingController(text: asset.assignedToRoom);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('assets.assign.title'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: roomCtrl,
              decoration: InputDecoration(
                  labelText: 'assets.assign.to_room'.tr()),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('app.cancel'.tr())),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(context);
              final prov =
                  context.read<InventoryProvider>();
              final ok = await prov.assignAsset(
                  asset.id, null, roomCtrl.text.trim());
              if (ok && context.mounted) {
                ProfSnackbar.show(context, variant: ProfSnackbarVariant.success,
                    message: 'assets.assign.confirm'.tr());
              }
            },
            child: Text('assets.assign.confirm'.tr()),
          ),
        ],
      ),
    );
  }

  void _showConditionDialog(BuildContext context) {
    String selected = asset.condition;
    const conditions = [
      'excellent',
      'good',
      'fair',
      'needs_repair',
      'damaged',
      'disposed'
    ];
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('assets.condition.excellent'.tr().split('.').first),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: conditions
                .map((c) => RadioListTile<String>(
                      title: Text('assets.condition.$c'.tr()),
                      value: c,
                      groupValue: selected,
                      onChanged: (v) => setS(() => selected = v!),
                      activeColor: AppColors.primary,
                    ))
                .toList(),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('app.cancel'.tr())),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white),
              onPressed: () async {
                Navigator.pop(ctx);
                await context
                    .read<InventoryProvider>()
                    .updateCondition(asset.id, selected, null);
              },
              child: Text('app.save'.tr()),
            ),
          ],
        ),
      ),
    );
  }
}

class _MaintenanceHistory extends StatelessWidget {
  const _MaintenanceHistory({required this.requests});
  final List<MaintenanceRequestModel> requests;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('assets.maintenance_history'.tr(),
                    style: AppTextStyles.forLocale(context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 14,
                        weight: FontWeight.w600)),
                TextButton(
                  onPressed: () => context
                      .push('/school-admin/inventory/maintenance'),
                  child: Text('app.see_all'.tr(),
                      style: const TextStyle(
                          color: AppColors.primary, fontSize: 12)),
                ),
              ],
            ),
            ...requests.map((r) => _MaintRow(req: r)),
          ],
        ),
      ),
    );
  }
}

class _MaintRow extends StatelessWidget {
  const _MaintRow({required this.req});
  final MaintenanceRequestModel req;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(right: AppSpacing.sm, top: 2),
            decoration: BoxDecoration(
              color: req.priorityColor,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text(
              req.issueDescription,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.forLocale(context,
                  color: Theme.of(context).colorScheme.onSurface, size: 12,
                  weight: FontWeight.w400),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: req.statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'maintenance.status.${req.status}'.tr(),
              style: TextStyle(
                  color: req.statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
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
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
