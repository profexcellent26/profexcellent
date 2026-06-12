import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/inventory/data/models/asset_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/maintenance_request_model.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';

class MaintenanceFormScreen extends StatefulWidget {
  const MaintenanceFormScreen({
    super.key,
    this.request,
    this.resolveMode = false,
    this.preselectedAssetId,
  });
  final MaintenanceRequestModel? request;
  final bool resolveMode;
  final String? preselectedAssetId;

  @override
  State<MaintenanceFormScreen> createState() => _MaintenanceFormScreenState();
}

class _MaintenanceFormScreenState extends State<MaintenanceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _issueCtrl = TextEditingController();
  final _assignedCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _resolutionCtrl = TextEditingController();
  final _actualCostCtrl = TextEditingController();
  final _assetSearchCtrl = TextEditingController();

  String _priority = 'medium';
  String _finalCondition = 'good';
  AssetModel? _selectedAsset;
  List<AssetModel> _assetResults = [];

  static const _priorities = ['critical', 'high', 'medium', 'low'];
  static const _conditions = [
    'excellent', 'good', 'fair', 'needs_repair', 'damaged'
  ];

  @override
  void initState() {
    super.initState();
    final r = widget.request;
    if (r != null) {
      _issueCtrl.text = r.issueDescription;
      _assignedCtrl.text = r.assignedTo ?? '';
      _costCtrl.text = r.estimatedCost?.toString() ?? '';
      _resolutionCtrl.text = r.resolutionNotes ?? '';
      _actualCostCtrl.text = r.actualCost?.toString() ?? '';
      _priority = r.priority;
    }
    if (widget.preselectedAssetId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final prov = context.read<InventoryProvider>();
        await prov.loadAssetById(widget.preselectedAssetId!);
        setState(() => _selectedAsset = prov.selectedAsset);
      });
    }
  }

  @override
  void dispose() {
    _issueCtrl.dispose();
    _assignedCtrl.dispose();
    _costCtrl.dispose();
    _resolutionCtrl.dispose();
    _actualCostCtrl.dispose();
    _assetSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchAssets(String query) async {
    if (query.length < 2) return;
    final prov = context.read<InventoryProvider>();
    await prov.loadAssets(search: query, refresh: true);
    setState(() => _assetResults = prov.assets.take(8).toList());
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAsset == null && widget.request == null) return;
    final prov = context.read<InventoryProvider>();
    bool ok;
    if (widget.resolveMode && widget.request != null) {
      ok = await prov.resolveMaintenanceRequest(widget.request!.id, {
        'resolution_notes': _resolutionCtrl.text.trim(),
        if (_actualCostCtrl.text.isNotEmpty)
          'actual_cost': double.tryParse(_actualCostCtrl.text),
        'final_condition': _finalCondition,
      });
      if (ok && mounted) {
        ProfSnackbar.show(context, variant: ProfSnackbarVariant.success,
            message: 'maintenance.resolve.success'.tr());
        context.pop();
      }
      return;
    }
    final body = {
      'asset_id': _selectedAsset?.id ?? widget.request?.assetId ?? '',
      'issue_description': _issueCtrl.text.trim(),
      'priority': _priority,
      if (_assignedCtrl.text.isNotEmpty)
        'assigned_to': _assignedCtrl.text.trim(),
      if (_costCtrl.text.isNotEmpty)
        'estimated_cost': double.tryParse(_costCtrl.text),
    };
    if (widget.request == null) {
      ok = await prov.createMaintenanceRequest(body);
    } else {
      ok = await prov.updateMaintenanceRequest(widget.request!.id, body);
    }
    if (ok && mounted) {
      ProfSnackbar.show(context, variant: ProfSnackbarVariant.success,
          message: widget.request == null
              ? 'maintenance.create.success'.tr()
              : 'app.saved'.tr());
      context.pop();
    } else if (!ok && mounted) {
      ProfSnackbar.show(context, variant: ProfSnackbarVariant.error, message: prov.error ?? 'app.error.generic'.tr());
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<InventoryProvider>();
    final isResolve = widget.resolveMode;
    final isEdit = widget.request != null && !isResolve;

    return Scaffold(
      appBar: AppBar(
        title: Text(isResolve
            ? 'maintenance.resolve'.tr()
            : isEdit
                ? 'maintenance.title'.tr()
                : 'maintenance.new_request'.tr()),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.huge),
          children: [
            if (!isResolve) ...[
              if (widget.request == null) ...[
                ProfCard(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('maintenance.asset'.tr(),
                            style: AppTextStyles.forLocale(context,
                                color:
                                    Theme.of(context).colorScheme.onSurface,
                                size: 14,
                                weight: FontWeight.w600)),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          controller: _assetSearchCtrl,
                          decoration: InputDecoration(
                            hintText: 'assets.search'.tr(),
                            prefixIcon: const Icon(Icons.search),
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: _searchAssets,
                        ),
                        if (_assetResults.isNotEmpty)
                          Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: Colors.grey.withOpacity(0.2)),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.medium),
                            ),
                            child: ListView.builder(
                              shrinkWrap: true,
                              physics:
                                  const NeverScrollableScrollPhysics(),
                              itemCount: _assetResults.length,
                              itemBuilder: (_, i) {
                                final a = _assetResults[i];
                                return ListTile(
                                  title: Text(a.name),
                                  subtitle: Text(a.assetCode ?? ''),
                                  selected: _selectedAsset?.id == a.id,
                                  selectedTileColor:
                                      AppColors.primary.withOpacity(0.05),
                                  onTap: () {
                                    setState(() {
                                      _selectedAsset = a;
                                      _assetResults = [];
                                      _assetSearchCtrl.text = a.name;
                                    });
                                  },
                                );
                              },
                            ),
                          ),
                        if (_selectedAsset != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          _SelectedAssetCard(asset: _selectedAsset!),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              ProfCard(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('maintenance.issue'.tr(),
                          style: AppTextStyles.forLocale(context,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 14,
                              weight: FontWeight.w600)),
                      const SizedBox(height: AppSpacing.sm),
                      ProfTextField(
                        controller: _issueCtrl,
                        label: 'maintenance.issue'.tr(),
                        maxLines: 4,
                        validator: (v) =>
                            v == null || v.isEmpty ? 'app.required'.tr() : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ProfCard(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('maintenance.priority.medium'.tr(),
                          style: AppTextStyles.forLocale(context,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 14,
                              weight: FontWeight.w600)),
                      const SizedBox(height: AppSpacing.sm),
                      ..._priorities.map((p) {
                        final colors = {
                          'critical': AppColors.error,
                          'high': Colors.orange,
                          'medium': AppColors.warning,
                          'low': AppColors.primary,
                        };
                        final color = colors[p] ?? Colors.grey;
                        return RadioListTile<String>(
                          value: p,
                          groupValue: _priority,
                          onChanged: (v) =>
                              setState(() => _priority = v!),
                          title: Row(
                            children: [
                              Icon(
                                p == 'critical'
                                    ? Icons.emergency
                                    : p == 'high'
                                        ? Icons.priority_high
                                        : p == 'medium'
                                            ? Icons.remove
                                            : Icons.arrow_downward,
                                color: color,
                                size: 16,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text('maintenance.priority.$p'.tr(),
                                  style: TextStyle(color: color)),
                            ],
                          ),
                          activeColor: color,
                        );
                      }),
                      const SizedBox(height: AppSpacing.sm),
                      ProfTextField(
                          controller: _assignedCtrl,
                          label: 'maintenance.assigned_to'.tr()),
                      const SizedBox(height: AppSpacing.sm),
                      ProfTextField(
                        controller: _costCtrl,
                        label: 'maintenance.estimated_cost'.tr(),
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              ProfCard(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('maintenance.resolution_notes'.tr(),
                          style: AppTextStyles.forLocale(context,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 14,
                              weight: FontWeight.w600)),
                      const SizedBox(height: AppSpacing.sm),
                      ProfTextField(
                        controller: _resolutionCtrl,
                        label: 'maintenance.resolution_notes'.tr(),
                        maxLines: 4,
                        validator: (v) =>
                            v == null || v.isEmpty ? 'app.required'.tr() : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ProfTextField(
                        controller: _actualCostCtrl,
                        label: 'maintenance.actual_cost'.tr(),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text('maintenance.final_condition'.tr(),
                          style: AppTextStyles.forLocale(context,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 13,
                  weight: FontWeight.w400)),
                      const SizedBox(height: AppSpacing.xs),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _conditions.map((c) {
                            final selected = _finalCondition == c;
                            return Padding(
                              padding: const EdgeInsets.only(right: AppSpacing.xs),
                              child: ChoiceChip(
                                label: Text('assets.condition.$c'.tr(),
                                    style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                        fontSize: 11)),
                                selected: selected,
                                onSelected: (_) =>
                                    setState(() => _finalCondition = c),
                                selectedColor: AppColors.primary,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          child: ElevatedButton(
            onPressed: prov.isSaving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isResolve ? AppColors.success : AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            child: prov.isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : Text(isResolve
                    ? 'maintenance.resolve'.tr()
                    : widget.request == null
                        ? 'maintenance.new_request'.tr()
                        : 'app.save'.tr()),
          ),
        ),
      ),
    );
  }
}

class _SelectedAssetCard extends StatelessWidget {
  const _SelectedAssetCard({required this.asset});
  final AssetModel asset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
            child: const Icon(Icons.devices_other_outlined,
                color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(asset.name,
                    style: AppTextStyles.forLocale(context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 13,
                        weight: FontWeight.w600)),
                if (asset.assetCode != null)
                  Text(asset.assetCode!,
                      style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10,
                          color: Colors.grey)),
              ],
            ),
          ),
          Icon(Icons.check_circle, color: AppColors.success, size: 20),
        ],
      ),
    );
  }
}
