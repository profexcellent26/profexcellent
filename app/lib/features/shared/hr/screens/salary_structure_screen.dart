import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/hr/data/models/salary_structure_model.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';

class SalaryStructureScreen extends StatefulWidget {
  const SalaryStructureScreen({super.key});

  @override
  State<SalaryStructureScreen> createState() =>
      _SalaryStructureScreenState();
}

class _SalaryStructureScreenState extends State<SalaryStructureScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HrProvider>().loadSalaryStructures();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<HrProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('hr.salary.structure'.tr()),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddSheet(context, prov),
          ),
        ],
      ),
      body: prov.state == HrUiState.loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : prov.salaryStructures.isEmpty
              ? ProfEmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'hr.salary.empty.title'.tr(),
                  subtitle: 'hr.salary.empty.subtitle'.tr(),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: prov.salaryStructures.length,
                  itemBuilder: (ctx, i) =>
                      _StructureCard(structure: prov.salaryStructures[i]),
                ),
    );
  }

  void _showAddSheet(BuildContext context, HrProvider prov) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
      ),
      builder: (ctx) => _AddStructureSheet(
        onSave: (data) async {
          Navigator.of(ctx).pop();
          await prov.createSalaryStructure(data);
          if (!context.mounted) return;
          if (prov.state == HrUiState.error) {
            ProfSnackbar.show(
              context,
              variant: ProfSnackbarVariant.error,
              message: (prov.errorKey ?? 'app.error.generic').tr(),
            );
          } else {
            ProfSnackbar.show(
              context,
              variant: ProfSnackbarVariant.success,
              message: 'hr.salary.structure_created'.tr(),
            );
          }
        },
      ),
    );
  }
}

class _StructureCard extends StatelessWidget {
  const _StructureCard({required this.structure});
  final SalaryStructureModel structure;

  @override
  Widget build(BuildContext context) {
    final earnings = structure.components
        .where((c) => c.type == 'earning')
        .toList();
    final deductions = structure.components
        .where((c) => c.type == 'deduction')
        .toList();

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ExpansionTile(
        title: Text(
          structure.name,
          style: AppTextStyles.forLocale(
            context,
            size: 15,
            weight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface),
        ),
        subtitle: Text(
          '${earnings.length} gains  •  ${deductions.length} retenues',
          style: AppTextStyles.forLocale(
            context,
            size: 12,
            color: Theme.of(context)
                .colorScheme
                .onSurface
                .withValues(alpha: 0.6),
                  weight: FontWeight.w400),
        ),
        children: [
          if (earnings.isNotEmpty) ...[
            _ComponentsSection(
              title: 'hr.payslip.earnings'.tr(),
              color: AppColors.success,
              components: earnings,
            ),
          ],
          if (deductions.isNotEmpty) ...[
            _ComponentsSection(
              title: 'hr.payslip.deductions'.tr(),
              color: AppColors.error,
              components: deductions,
            ),
          ],
          if (structure.components.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                'hr.salary.no_components'.tr(),
                style: const TextStyle(color: Colors.grey),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _ComponentsSection extends StatelessWidget {
  const _ComponentsSection({
    required this.title,
    required this.color,
    required this.components,
  });
  final String title;
  final Color color;
  final List<SalaryComponentModel> components;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.xs),
          child: Text(
            title,
            style: AppTextStyles.forLocale(
              context,
              color: color,
              size: 12,
              weight: FontWeight.w700,
            ),
          ),
        ),
        ...components.map((c) => ListTile(
              dense: true,
              title: Text(c.name),
              trailing: Text(
                c.calculationType == 'percentage'
                    ? '${c.value}%'
                    : '${c.value.toStringAsFixed(0)} MAD',
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                c.calculationType == 'percentage'
                    ? 'hr.salary.component.percentage'.tr()
                    : 'hr.salary.component.fixed'.tr(),
                style: const TextStyle(fontSize: 10),
              ),
            )),
      ],
    );
  }
}

class _AddStructureSheet extends StatefulWidget {
  const _AddStructureSheet({required this.onSave});
  final Future<void> Function(Map<String, dynamic>) onSave;

  @override
  State<_AddStructureSheet> createState() => _AddStructureSheetState();
}

class _AddStructureSheetState extends State<_AddStructureSheet> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final List<Map<String, dynamic>> _components = [];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'hr.salary.structure'.tr(),
              style: AppTextStyles.forLocale(
                context,
                size: 18,
                weight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface),
            ),
            const SizedBox(height: AppSpacing.md),
            ProfTextField(
              controller: _nameCtrl,
              label: 'app.name'.tr(),
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              controller: _descCtrl,
              label: 'app.description'.tr(),
              maxLines: 2,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Text(
                  'hr.salary.components'.tr(),
                  style: AppTextStyles.forLocale(
                    context,
                    size: 13,
                    weight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface),
                ),
                const Spacer(),
                TextButton.icon(
                  icon: const Icon(Icons.add, size: 16),
                  label: Text('app.add'.tr()),
                  onPressed: _addComponent,
                ),
              ],
            ),
            ..._components.asMap().entries.map((e) {
              final i = e.key;
              final c = e.value;
              return ListTile(
                dense: true,
                title: Text(c['name'] ?? ''),
                subtitle: Text(
                  '${c['type'] == 'earning' ? '▲' : '▼'} '
                  '${c['calculation_type'] == 'percentage' ? '${c['value']}%' : '${c['value']} MAD'}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline,
                      size: 16, color: AppColors.error),
                  onPressed: () =>
                      setState(() => _components.removeAt(i)),
                ),
              );
            }),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: _nameCtrl.text.trim().isEmpty
                    ? null
                    : () => widget.onSave({
                          'name': _nameCtrl.text.trim(),
                          'description': _descCtrl.text.trim(),
                          'components': _components,
                        }),
                child: Text('app.save'.tr()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addComponent() {
    final nameCtrl = TextEditingController();
    final valueCtrl = TextEditingController();
    String type = 'earning';
    String calcType = 'fixed';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text('hr.salary.add_component'.tr()),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                    labelText: 'app.name'.tr(),
                    border: const OutlineInputBorder()),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                    labelText: 'app.type'.tr(),
                    border: const OutlineInputBorder()),
                value: type,
                items: [
                  DropdownMenuItem(
                    value: 'earning',
                    child: Text(
                        'hr.salary.component.earning'.tr()),
                  ),
                  DropdownMenuItem(
                    value: 'deduction',
                    child: Text(
                        'hr.salary.component.deduction'.tr()),
                  ),
                ],
                onChanged: (v) => setDialog(() => type = v!),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                    labelText: 'app.calculation'.tr(),
                    border: const OutlineInputBorder()),
                value: calcType,
                items: [
                  DropdownMenuItem(
                    value: 'fixed',
                    child: Text(
                        'hr.salary.component.fixed'.tr()),
                  ),
                  DropdownMenuItem(
                    value: 'percentage',
                    child: Text(
                        'hr.salary.component.percentage'.tr()),
                  ),
                ],
                onChanged: (v) => setDialog(() => calcType = v!),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: valueCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'app.value'.tr(),
                  border: const OutlineInputBorder(),
                  suffix: Text(
                      calcType == 'percentage' ? '%' : 'MAD'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('app.cancel'.tr()),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isNotEmpty &&
                    valueCtrl.text.trim().isNotEmpty) {
                  setState(() => _components.add({
                        'name': nameCtrl.text.trim(),
                        'type': type,
                        'calculation_type': calcType,
                        'value':
                            double.tryParse(valueCtrl.text) ?? 0,
                        'is_taxable': false,
                        'sort_order': _components.length,
                      }));
                  Navigator.of(ctx).pop();
                }
              },
              child: Text('app.add'.tr()),
            ),
          ],
        ),
      ),
    );
  }
}
