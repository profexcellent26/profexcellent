import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/plan_model.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';

class PlanFormScreen extends StatefulWidget {
  const PlanFormScreen({super.key, this.plan});
  final PlanModel? plan;

  @override
  State<PlanFormScreen> createState() => _PlanFormScreenState();
}

class _PlanFormScreenState extends State<PlanFormScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceMonthlyCtrl = TextEditingController();
  final _priceYearlyCtrl = TextEditingController();
  final _maxStudentsCtrl = TextEditingController();
  final _maxTeachersCtrl = TextEditingController();
  final _storageCtrl = TextEditingController();
  final _trialCtrl = TextEditingController(text: '30');
  int _sortOrder = 0;
  bool _isVisible = true;

  final Set<String> _selectedFeatures = {};

  static const _allFeatures = [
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

  @override
  void initState() {
    super.initState();
    final p = widget.plan;
    if (p != null) {
      _nameCtrl.text = p.name;
      _descCtrl.text = p.description;
      _priceMonthlyCtrl.text = p.priceMonthly.toStringAsFixed(0);
      _priceYearlyCtrl.text = p.priceYearly.toStringAsFixed(0);
      _maxStudentsCtrl.text =
          p.maxStudents?.toString() ?? '';
      _maxTeachersCtrl.text = p.maxTeachers?.toString() ?? '';
      _storageCtrl.text = p.maxStorageGb.toString();
      _trialCtrl.text = p.trialDays.toString();
      _sortOrder = p.sortOrder;
      _isVisible = p.isVisible;
      _selectedFeatures.addAll(p.featuresJson);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl, _descCtrl, _priceMonthlyCtrl, _priceYearlyCtrl,
      _maxStudentsCtrl, _maxTeachersCtrl, _storageCtrl, _trialCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SuperAdminProvider>();
    final editing = widget.plan != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(editing
            ? 'super_admin.plans.title'.tr()
            : 'super_admin.plans.add'.tr()),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfTextField(
              controller: _nameCtrl,
              label: 'plans.title'.tr(),
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              controller: _descCtrl,
              label: 'super_admin.plans.title'.tr(),
              variant: ProfTextFieldVariant.multiline,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: ProfTextField(
                    controller: _priceMonthlyCtrl,
                    label: 'subscription.billing.monthly'.tr(),
                    keyboardType: TextInputType.number,
                    suffix: const Text('MAD'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ProfTextField(
                    controller: _priceYearlyCtrl,
                    label: 'subscription.billing.annual'.tr(),
                    keyboardType: TextInputType.number,
                    suffix: const Text('MAD'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: ProfTextField(
                    controller: _maxStudentsCtrl,
                    label: 'plans.limits.students'.tr(),
                    keyboardType: TextInputType.number,
                    hint: '0 = ∞',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ProfTextField(
                    controller: _maxTeachersCtrl,
                    label: 'plans.limits.teachers'.tr(),
                    keyboardType: TextInputType.number,
                    hint: '0 = ∞',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: ProfTextField(
                    controller: _storageCtrl,
                    label: 'plans.limits.storage'.tr(),
                    keyboardType: TextInputType.number,
                    suffix: const Text('GB'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ProfTextField(
                    controller: _trialCtrl,
                    label: 'subscription.days_remaining'.tr(),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'plans.features'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 15,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ..._allFeatures.map((feat) => SwitchListTile(
                  dense: true,
                  title: Text(feat.$2.tr()),
                  value: _selectedFeatures.contains(feat.$1),
                  onChanged: (v) => setState(() {
                    if (v) {
                      _selectedFeatures.add(feat.$1);
                    } else {
                      _selectedFeatures.remove(feat.$1);
                    }
                  }),
                )),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'is_visible',
                    style: AppTextStyles.forLocale(
                      context,
                      color: Theme.of(context).colorScheme.onSurface,
                      size: 14,
                      weight: FontWeight.w400,
                    ),
                  ),
                ),
                Switch(
                  value: _isVisible,
                  onChanged: (v) => setState(() => _isVisible = v),
                ),
              ],
            ),
            Row(
              children: [
                Text(
                  'Sort: $_sortOrder',
                  style: AppTextStyles.forLocale(
                    context,
                    color: AppColors.outlineLight,
                    size: 13,
                    weight: FontWeight.w400,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed: _sortOrder > 0
                      ? () => setState(() => _sortOrder--)
                      : null,
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => setState(() => _sortOrder++),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: ProfButton(
                isLoading: prov.isSaving,
                onPressed: prov.isSaving ? null : () => _submit(prov),
                label: editing ? 'app.save'.tr() : 'super_admin.plans.add'.tr(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit(SuperAdminProvider prov) async {
    final body = {
      'name': _nameCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'price_monthly':
          double.tryParse(_priceMonthlyCtrl.text) ?? 0,
      'price_yearly':
          double.tryParse(_priceYearlyCtrl.text) ?? 0,
      'max_students': _maxStudentsCtrl.text.isEmpty
          ? null
          : int.tryParse(_maxStudentsCtrl.text),
      'max_teachers': _maxTeachersCtrl.text.isEmpty
          ? null
          : int.tryParse(_maxTeachersCtrl.text),
      'max_storage_gb': int.tryParse(_storageCtrl.text) ?? 5,
      'features_json': _selectedFeatures.toList(),
      'trial_days': int.tryParse(_trialCtrl.text) ?? 30,
      'is_visible': _isVisible,
      'sort_order': _sortOrder,
    };

    final ok = await prov.savePlan(body, id: widget.plan?.id);
    if (!mounted) return;
    if (ok) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'app.success'.tr(),
      );
      context.pop();
    } else {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: 'app.error.generic'.tr(),
      );
    }
  }
}
