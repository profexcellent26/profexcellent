import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';

class SchoolDetailAdminScreen extends StatefulWidget {
  const SchoolDetailAdminScreen({super.key, required this.schoolId});
  final String schoolId;

  @override
  State<SchoolDetailAdminScreen> createState() =>
      _SchoolDetailAdminScreenState();
}

class _SchoolDetailAdminScreenState extends State<SchoolDetailAdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        context.read<SuperAdminProvider>().loadSchoolDetail(widget.schoolId));
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SuperAdminProvider>();
    final data = prov.schoolDetail;

    return Scaffold(
      appBar: AppBar(
        title: Text(data?['name'] as String? ??
            'super_admin.schools.title'.tr()),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: 'admissions.tabs.dossier'.tr()),
            Tab(text: 'super_admin.subscriptions.title'.tr()),
            Tab(text: 'super_admin.usage.students'.tr()),
          ],
        ),
      ),
      body: prov.state == SuperAdminUiState.loading && data == null
          ? const ProfSkeletonLoader()
          : data == null
              ? Center(child: Text('app.error.generic'.tr()))
              : TabBarView(
                  controller: _tabs,
                  children: [
                    _InfoTab(data: data, prov: prov),
                    _SubscriptionTab(data: data, prov: prov),
                    _UsageTab(data: data),
                  ],
                ),
    );
  }
}

// ── Info Tab ──────────────────────────────────────────────────────────────────

class _InfoTab extends StatelessWidget {
  const _InfoTab({required this.data, required this.prov});
  final Map<String, dynamic> data;
  final SuperAdminProvider prov;

  @override
  Widget build(BuildContext context) {
    final school = data['school'] as Map<String, dynamic>? ?? {};
    final admin = data['admin_user'] as Map<String, dynamic>? ?? {};

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ProfCard(
          variant: ProfCardVariant.elevated,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${school['name'] ?? ''}',
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 18,
                  weight: FontWeight.w700,
                ),
              ),
              Text(
                '${school['domain'] ?? ''}',
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.outlineLight,
                  size: 13,
                  weight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ProfCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${admin['name'] ?? ''}',
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 14,
                  weight: FontWeight.w600,
                ),
              ),
              Text(
                '${admin['email'] ?? ''}',
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.secondary,
                  size: 13,
                  weight: FontWeight.w400,
                ),
              ),
              if (admin['phone'] != null)
                Text('${admin['phone']}',
                    style: AppTextStyles.forLocale(
                      context,
                      color: AppColors.outlineLight,
                      size: 13,
                      weight: FontWeight.w400,
                    )),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.pause_circle_outline),
                label: Text('super_admin.schools.suspend'.tr()),
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.warning),
                onPressed: () => _showStatusDialog(
                    context, prov, '${school['id'] ?? ''}', 'suspended'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline,
                    color: AppColors.error),
                label: Text(
                  'super_admin.schools.delete'.tr(),
                  style:
                      const TextStyle(color: AppColors.error),
                ),
                onPressed: () => _showDeleteDialog(
                    context, prov, '${school['id'] ?? ''}'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showStatusDialog(BuildContext context, SuperAdminProvider prov,
      String id, String status) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('super_admin.schools.suspend'.tr()),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('app.cancel'.tr())),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await prov.updateSchoolStatus(id, status, ctrl.text);
            },
            child: Text('app.confirm'.tr()),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(
      BuildContext context, SuperAdminProvider prov, String id) {
    ProfDialog.show(
      context,
      variant: ProfDialogVariant.error,
      title: 'super_admin.schools.delete'.tr(),
      message: 'super_admin.schools.delete.confirm'.tr(),
      confirmLabel: 'app.delete'.tr(),
      cancelLabel: 'app.cancel'.tr(),
      onConfirm: () async {
        await prov.updateSchoolStatus(id, 'deleted', 'Admin deleted');
      },
    );
  }
}

// ── Subscription Tab ──────────────────────────────────────────────────────────

class _SubscriptionTab extends StatelessWidget {
  const _SubscriptionTab({required this.data, required this.prov});
  final Map<String, dynamic> data;
  final SuperAdminProvider prov;

  @override
  Widget build(BuildContext context) {
    final sub = data['subscription'] as Map<String, dynamic>? ?? {};
    final invoices =
        (data['invoices'] as List? ?? []).cast<Map<String, dynamic>>();
    final fmt = DateFormat('dd/MM/yyyy');

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ProfCard(
          variant: ProfCardVariant.elevated,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${sub['plan']?['name'] ?? '—'}',
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 16,
                  weight: FontWeight.w700,
                ),
              ),
              Text(
                '${sub['status'] ?? ''}',
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.outlineLight,
                  size: 13,
                  weight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (sub['start_date'] != null && sub['end_date'] != null) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      fmt.format(DateTime.tryParse(
                              '${sub['start_date']}') ??
                          DateTime.now()),
                      style: AppTextStyles.forLocale(
                        context,
                        color: AppColors.outlineLight,
                        size: 12,
                        weight: FontWeight.w400,
                      ),
                    ),
                    Text(
                      fmt.format(DateTime.tryParse(
                              '${sub['end_date']}') ??
                          DateTime.now()),
                      style: AppTextStyles.forLocale(
                        context,
                        color: AppColors.outlineLight,
                        size: 12,
                        weight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: 0.6,
                  backgroundColor: AppColors.outlineLight,
                  valueColor:
                      const AlwaysStoppedAnimation(AppColors.primary),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        FilledButton.icon(
          icon: const Icon(Icons.add),
          label: Text('super_admin.subscriptions.manual'.tr()),
          onPressed: () => _showManualSubSheet(context, prov),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'subscription.invoice.title'.tr(),
          style: AppTextStyles.forLocale(
            context,
            color: Theme.of(context).colorScheme.onSurface,
            size: 15,
            weight: FontWeight.w700,
          ),
        ),
        ...invoices.map((inv) => ProfCard(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${inv['invoice_number'] ?? ''}',
                      style: AppTextStyles.forLocale(
                        context,
                        color:
                            Theme.of(context).colorScheme.onSurface,
                        size: 13,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    '${inv['amount'] ?? ''} ${inv['currency'] ?? 'MAD'}',
                    style: AppTextStyles.forLocale(
                      context,
                      color: Theme.of(context).colorScheme.onSurface,
                      size: 13,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(Icons.download_outlined,
                      size: 18, color: AppColors.outlineLight),
                ],
              ),
            )),
      ],
    );
  }

  void _showManualSubSheet(
      BuildContext context, SuperAdminProvider prov) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _ManualSubSheet(prov: prov),
    );
  }
}

class _ManualSubSheet extends StatefulWidget {
  const _ManualSubSheet({required this.prov});
  final SuperAdminProvider prov;

  @override
  State<_ManualSubSheet> createState() => _ManualSubSheetState();
}

class _ManualSubSheetState extends State<_ManualSubSheet> {
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  DateTime _start = DateTime.now();
  DateTime _end = DateTime.now().add(const Duration(days: 365));

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'super_admin.subscriptions.manual'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 16,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _start,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (d != null) setState(() => _start = d);
                  },
                  child: Text(fmt.format(_start)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _end,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (d != null) setState(() => _end = d);
                  },
                  child: Text(fmt.format(_end)),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _amountCtrl,
            decoration: InputDecoration(
              labelText: 'subscription.invoice.title'.tr(),
              border: const OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _refCtrl,
            decoration: const InputDecoration(
              labelText: 'Référence',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () async {
                Navigator.pop(context);
                await widget.prov.createManualSubscription({
                  'start_date': _start.toIso8601String().split('T').first,
                  'end_date': _end.toIso8601String().split('T').first,
                  'amount': double.tryParse(_amountCtrl.text) ?? 0,
                  'payment_method': 'manual',
                  'reference': _refCtrl.text,
                });
              },
              child: Text('app.confirm'.tr()),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Usage Tab ─────────────────────────────────────────────────────────────────

class _UsageTab extends StatelessWidget {
  const _UsageTab({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final usage = data['usage_stats'] as Map<String, dynamic>? ?? {};
    final plan = (data['subscription'] as Map<String, dynamic>?)?['plan']
            as Map<String, dynamic>? ??
        {};

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        _UsageStat(
          label: 'super_admin.usage.students'.tr(),
          value: int.tryParse('${usage['student_count'] ?? 0}') ?? 0,
          max: plan['max_students'] == null
              ? null
              : int.tryParse('${plan['max_students']}'),
        ),
        _UsageStat(
          label: 'super_admin.usage.teachers'.tr(),
          value: int.tryParse('${usage['teacher_count'] ?? 0}') ?? 0,
          max: plan['max_teachers'] == null
              ? null
              : int.tryParse('${plan['max_teachers']}'),
        ),
        _UsageStat(
          label: 'super_admin.usage.storage'.tr(),
          value: int.tryParse('${usage['storage_used_mb'] ?? 0}') ?? 0,
          max: plan['max_storage_gb'] != null
              ? (int.tryParse('${plan['max_storage_gb']}') ?? 5) * 1024
              : null,
          unit: 'MB',
        ),
        _UsageStat(
          label: 'super_admin.usage.active_users'.tr(),
          value:
              int.tryParse('${usage['active_users_today'] ?? 0}') ?? 0,
          max: null,
        ),
      ],
    );
  }
}

class _UsageStat extends StatelessWidget {
  const _UsageStat({
    required this.label,
    required this.value,
    required this.max,
    this.unit = '',
  });
  final String label;
  final int value;
  final int? max;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final ratio =
        max == null || max == 0 ? 0.0 : (value / max!).clamp(0.0, 1.0);
    final color = ratio > 0.8 ? AppColors.error : AppColors.success;
    return ProfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 13,
                  weight: FontWeight.w600,
                ),
              ),
              Text(
                max == null
                    ? '$value$unit'
                    : '$value$unit / $max$unit',
                style: AppTextStyles.forLocale(
                  context,
                  color: color,
                  size: 13,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (max != null) ...[
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: ratio,
              backgroundColor: AppColors.outlineLight,
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 6,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ],
      ),
    );
  }
}
