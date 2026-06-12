import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';

class StaffFormScreen extends StatefulWidget {
  const StaffFormScreen({super.key, this.staffId});
  final String? staffId;

  @override
  State<StaffFormScreen> createState() => _StaffFormScreenState();
}

class _StaffFormScreenState extends State<StaffFormScreen> {
  final _form = GlobalKey<FormState>();

  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _jobTitleCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _baseSalaryCtrl = TextEditingController();

  String _department = 'administration';
  String _contractType = 'permanent';
  DateTime? _joinDate;
  String? _salaryStructureId;

  bool get _isEdit => widget.staffId != null;

  static const _departments = [
    'administration', 'accounting', 'maintenance',
    'security', 'canteen', 'other',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prov = context.read<HrProvider>();
      await prov.loadSalaryStructures();
      if (!mounted) return;
      if (_isEdit) {
        await prov.loadStaffById(widget.staffId!);
        if (!mounted) return;
        final s = prov.staffDetail;
        if (s != null) {
          _firstNameCtrl.text = s.firstName;
          _lastNameCtrl.text = s.lastName;
          _emailCtrl.text = s.email;
          _jobTitleCtrl.text = s.jobTitle ?? '';
          _phoneCtrl.text = s.phone ?? '';
          _addressCtrl.text = s.address ?? '';
          setState(() {
            _department = s.department;
            _contractType = s.contractType;
            _joinDate = s.joinDate;
          });
        }
        await prov.loadEmployeeSalary(widget.staffId!);
        if (!mounted) return;
        if (prov.employeeSalary != null) {
          setState(() {
            _salaryStructureId = prov.employeeSalary!.structureId;
            _baseSalaryCtrl.text =
                prov.employeeSalary!.baseSalary.toStringAsFixed(0);
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _jobTitleCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _baseSalaryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<HrProvider>();
    final isLoading = prov.state == HrUiState.loading;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEdit ? 'hr.staff.edit'.tr() : 'hr.staff.add'.tr(),
        ),
        actions: [
          if (isLoading)
            const Padding(
              padding: EdgeInsets.only(right: AppSpacing.md),
              child: SizedBox.square(
                dimension: 22,
                child:
                    CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _submit,
              child: Text('app.save'.tr()),
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            _SectionHeader(label: 'teachers.form.account_section'.tr()),
            ProfTextField(
              controller: _firstNameCtrl,
              label: 'app.first_name'.tr(),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  v == null || v.isEmpty ? 'app.required'.tr() : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              controller: _lastNameCtrl,
              label: 'app.last_name'.tr(),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  v == null || v.isEmpty ? 'app.required'.tr() : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              controller: _emailCtrl,
              label: 'app.email'.tr(),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              enabled: !_isEdit,
              validator: (v) {
                if (v == null || v.isEmpty) return 'app.required'.tr();
                if (!v.contains('@')) return 'app.invalid_email'.tr();
                return null;
              },
            ),
            if (!_isEdit) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'teachers.form.password_auto_generated'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.secondary,
                  size: 12,
                  weight: FontWeight.w400),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            _SectionHeader(label: 'teachers.form.professional_section'.tr()),
            _Dropdown(
              label: 'hr.staff.department.administration'.tr(),
              value: _department,
              items: _departments
                  .map((d) => DropdownMenuItem(
                      value: d,
                      child: Text('hr.staff.department.$d'.tr())))
                  .toList(),
              onChanged: (v) => setState(() => _department = v!),
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              controller: _jobTitleCtrl,
              label: 'hr.staff.job_title'.tr(),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSpacing.sm),
            _Dropdown(
              label: 'teachers.contract_type'.tr(),
              value: _contractType,
              items: ['permanent', 'contract', 'part_time']
                  .map((c) => DropdownMenuItem(
                      value: c,
                      child:
                          Text('teachers.contract.$c'.tr())))
                  .toList(),
              onChanged: (v) => setState(() => _contractType = v!),
            ),
            const SizedBox(height: AppSpacing.sm),
            _DatePickerRow(
              label: 'teachers.join_date'.tr(),
              date: _joinDate,
              onPicked: (d) => setState(() => _joinDate = d),
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              controller: _phoneCtrl,
              label: 'app.phone'.tr(),
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              controller: _addressCtrl,
              label: 'app.address'.tr(),
              maxLines: 2,
            ),
            const SizedBox(height: AppSpacing.lg),
            _SectionHeader(label: 'hr.salary.structure'.tr()),
            if (prov.salaryStructures.isEmpty)
              Text(
                'hr.salary.empty'.tr(),
                style: AppTextStyles.forLocale(
                    context, color: AppColors.secondary, size: 13,
                  weight: FontWeight.w400),
              )
            else
              _Dropdown(
                label: 'hr.salary.structure'.tr(),
                value: _salaryStructureId,
                items: prov.salaryStructures
                    .map((s) =>
                        DropdownMenuItem(value: s.id, child: Text(s.name)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _salaryStructureId = v),
              ),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              controller: _baseSalaryCtrl,
              label: 'hr.salary.base'.tr(),
              keyboardType: TextInputType.number,
              suffix: const Text('MAD'),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final prov = context.read<HrProvider>();
    final body = <String, dynamic>{
      'first_name': _firstNameCtrl.text.trim(),
      'last_name': _lastNameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'department': _department,
      'job_title': _jobTitleCtrl.text.trim(),
      'contract_type': _contractType,
      'join_date': _joinDate != null
          ? DateFormat('yyyy-MM-dd').format(_joinDate!)
          : null,
      'phone': _phoneCtrl.text.trim(),
      'address': _addressCtrl.text.trim(),
      if (_salaryStructureId != null) 'structure_id': _salaryStructureId,
      if (_baseSalaryCtrl.text.isNotEmpty)
        'base_salary':
            double.tryParse(_baseSalaryCtrl.text) ?? 0,
    };

    if (_isEdit) {
      await prov.updateStaff(widget.staffId!, body);
    } else {
      final id = await prov.createStaff(body);
      if (!mounted) return;
      if (id != null) {
        ProfSnackbar.show(
          context,
          variant: ProfSnackbarVariant.success,
          message: 'hr.staff.create.success'.tr(),
        );
        context.go('/school-admin/staff/$id');
        return;
      }
    }

    if (!mounted) return;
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
        message: 'hr.staff.update.success'.tr(),
      );
      context.pop();
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        label.toUpperCase(),
        style: AppTextStyles.forLocale(
          context,
          color: AppColors.primary,
          size: 11,
          weight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });
  final String label;
  final String? value;
  final List<DropdownMenuItem<String>> items;
  final void Function(String?) onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      ),
      value: value,
      items: items,
      onChanged: onChanged,
    );
  }
}

class _DatePickerRow extends StatelessWidget {
  const _DatePickerRow({
    required this.label,
    required this.date,
    required this.onPicked,
  });
  final String label;
  final DateTime? date;
  final void Function(DateTime) onPicked;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.small),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime(1990),
          lastDate: DateTime.now(),
        );
        if (picked != null) onPicked(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        child: Text(
          date != null ? DateFormat('dd/MM/yyyy').format(date!) : '',
          style: AppTextStyles.forLocale(context, size: 14,
                  color: Theme.of(context).colorScheme.onSurface,
                  weight: FontWeight.w400),
        ),
      ),
    );
  }
}
