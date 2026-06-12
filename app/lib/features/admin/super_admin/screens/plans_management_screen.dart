import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/plan_model.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';

class PlansManagementScreen extends StatefulWidget {
  const PlansManagementScreen({super.key});

  @override
  State<PlansManagementScreen> createState() =>
      _PlansManagementScreenState();
}

class _PlansManagementScreenState extends State<PlansManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.read<SuperAdminProvider>().loadPlans());
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SuperAdminProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('super_admin.plans.title'.tr()),
        automaticallyImplyLeading: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/platform/plans/new'),
        icon: const Icon(Icons.add),
        label: Text('super_admin.plans.add'.tr()),
      ),
      body: prov.plans.isEmpty
          ? ProfEmptyState(
              icon: Icons.layers_outlined,
              title: 'super_admin.plans.title'.tr(),
              subtitle: 'app.empty.subtitle'.tr(),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: prov.plans.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, i) => _PlanCard(
                plan: prov.plans[i],
                onEdit: () => context
                    .push('/admin/platform/plans/${prov.plans[i].id}/edit'),
                onDelete: () => _confirmDelete(prov, prov.plans[i].id),
              ),
            ),
    );
  }

  void _confirmDelete(SuperAdminProvider prov, String id) {
    ProfDialog.show(
      context,
      variant: ProfDialogVariant.warning,
      title: 'super_admin.plans.archive'.tr(),
      message: 'super_admin.plans.archive'.tr(),
      confirmLabel: 'app.confirm'.tr(),
      cancelLabel: 'app.cancel'.tr(),
      onConfirm: () async {
        final ok = await prov.deletePlan(id);
        if (!mounted) return;
        ProfSnackbar.show(
          context,
          variant:
              ok ? ProfSnackbarVariant.success : ProfSnackbarVariant.error,
          message: ok ? 'app.success'.tr() : 'app.error.generic'.tr(),
        );
      },
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.onEdit,
    required this.onDelete,
  });
  final PlanModel plan;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    const allFeatures = [
      ('attendance', 'plans.feature.attendance'),
      ('timetable', 'plans.feature.timetable'),
      ('exams', 'plans.feature.exams'),
      ('report_cards', 'plans.feature.report_cards'),
      ('fees', 'plans.feature.fees'),
      ('hr_payroll', 'plans.feature.hr'),
      ('library', 'plans.feature.library'),
      ('inventory', 'plans.feature.inventory'),
      ('chat', 'plans.feature.chat'),
      ('ai_analytics', 'plans.feature.ai'),
      ('admissions', 'plans.feature.admissions'),
      ('lms_courses', 'plans.feature.lms'),
    ];

    return ProfCard(
      variant: ProfCardVariant.elevated,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  plan.name,
                  style: AppTextStyles.forLocale(
                    context,
                    color: plan.accentColor,
                    size: 16,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEdit),
              IconButton(
                  icon: const Icon(Icons.archive_outlined,
                      color: AppColors.error),
                  onPressed: onDelete),
            ],
          ),
          Text(
            '${plan.priceMonthly.toStringAsFixed(0)} MAD/mois · ${plan.priceYearly.toStringAsFixed(0)} MAD/an',
            style: AppTextStyles.forLocale(
              context,
              color: AppColors.outlineLight,
              size: 13,
              weight: FontWeight.w400,
            ),
          ),
          Text(
            plan.isUnlimited
                ? 'plans.unlimited'.tr()
                : '${plan.maxStudents} él. · ${plan.maxTeachers} ens.',
            style: AppTextStyles.forLocale(
              context,
              color: AppColors.outlineLight,
              size: 12,
              weight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: allFeatures.map((feat) {
              final included = plan.hasFeature(feat.$1);
              return Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: (included ? AppColors.success : AppColors.outlineLight)
                      .withValues(alpha: included ? 0.12 : 0.5),
                  borderRadius:
                      BorderRadius.circular(AppRadius.small),
                ),
                child: Text(
                  feat.$2.tr(),
                  style: AppTextStyles.forLocale(
                    context,
                    color: included
                        ? AppColors.success
                        : AppColors.outlineLight,
                    size: 10,
                    weight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
