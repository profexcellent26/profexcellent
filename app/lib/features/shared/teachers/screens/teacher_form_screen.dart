import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/teachers/providers/teacher_provider.dart';
import 'package:intl/intl.dart';

class TeacherFormScreen extends StatefulWidget {
  const TeacherFormScreen({super.key, this.teacherId});
  final String? teacherId;

  bool get isEditing => teacherId != null;

  @override
  State<TeacherFormScreen> createState() => _TeacherFormScreenState();
}

class _TeacherFormScreenState extends State<TeacherFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Account
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  // Professional
  final _specializationCtrl = TextEditingController();
  final _qualificationsCtrl = TextEditingController();
  final _experienceCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();

  String _contractType = 'permanent';
  String _status = 'active';
  DateTime? _joinDate;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final prov = context.read<TeacherProvider>();
        await prov.loadTeacherById(widget.teacherId!);
        _populateFields(prov);
      });
    }
  }

  void _populateFields(TeacherProvider prov) {
    final t = prov.detail;
    if (t == null) return;
    setState(() {
      _firstNameCtrl.text = t.firstName;
      _lastNameCtrl.text = t.lastName;
      _emailCtrl.text = t.email;
      _specializationCtrl.text = t.specialization ?? '';
      _qualificationsCtrl.text = t.qualifications ?? '';
      _experienceCtrl.text = '${t.yearsExperience}';
      _phoneCtrl.text = t.phone ?? '';
      _addressCtrl.text = t.address ?? '';
      _bioCtrl.text = t.bio ?? '';
      _contractType = t.contractType;
      _status = t.status;
      _joinDate = t.joinDate;
    });
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _specializationCtrl.dispose();
    _qualificationsCtrl.dispose();
    _experienceCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final prov = context.read<TeacherProvider>();
    final body = <String, dynamic>{
      'first_name': _firstNameCtrl.text.trim(),
      'last_name': _lastNameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'specialization': _specializationCtrl.text.trim(),
      'qualifications': _qualificationsCtrl.text.trim(),
      'years_experience': int.tryParse(_experienceCtrl.text.trim()) ?? 0,
      'phone': _phoneCtrl.text.trim(),
      'address': _addressCtrl.text.trim(),
      'bio': _bioCtrl.text.trim(),
      'contract_type': _contractType,
      'status': _status,
      if (_joinDate != null)
        'join_date': DateFormat('yyyy-MM-dd').format(_joinDate!),
    };

    if (widget.isEditing) {
      await prov.updateTeacher(widget.teacherId!, body);
      if (mounted) {
        if (prov.state == TeacherUiState.error) {
          ProfSnackbar.show(
              context,
              variant: ProfSnackbarVariant.error,
              message: (prov.errorKey ?? 'app.error.generic').tr());
        } else {
          ProfSnackbar.show(context, variant: ProfSnackbarVariant.success, message: 'teachers.update.success'.tr());
          context.pop();
        }
      }
    } else {
      final id = await prov.createTeacher(body);
      if (mounted) {
        if (id == null) {
          ProfSnackbar.show(
              context,
              variant: ProfSnackbarVariant.error,
              message: (prov.errorKey ?? 'app.error.generic').tr());
        } else {
          ProfSnackbar.show(context, variant: ProfSnackbarVariant.success, message: 'teachers.create.success'.tr());
          context.go('/school-admin/teachers/$id');
        }
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing
              ? 'teachers.edit'.tr()
              : 'teachers.add'.tr(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            _SectionHeader(
              icon: Icons.person_outline,
              title: 'teachers.form.account_section'.tr(),
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfCard(
              variant: ProfCardVariant.bordered,
              child: Column(
                children: [
                  ProfTextField(
                    controller: _firstNameCtrl,
                    label: 'students.form.first_name'.tr(),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? '—' : null,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ProfTextField(
                    controller: _lastNameCtrl,
                    label: 'students.form.last_name'.tr(),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? '—' : null,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ProfTextField(
                    controller: _emailCtrl,
                    label: 'auth.email'.tr(),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) =>
                        (v == null || !v.contains('@')) ? '—' : null,
                  ),
                  if (!widget.isEditing) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.1),
                        borderRadius:
                            BorderRadius.circular(AppRadius.small),
                        border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              color: AppColors.warning, size: 16),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              'teachers.form.password_auto_generated'.tr(),
                              style: AppTextStyles.forLocale(
                                context,
                                color: AppColors.warning,
                                size: 12,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _SectionHeader(
              icon: Icons.work_outline,
              title: 'teachers.form.professional_section'.tr(),
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfCard(
              variant: ProfCardVariant.bordered,
              child: Column(
                children: [
                  ProfTextField(
                    controller: _specializationCtrl,
                    label: 'teachers.specialization'.tr(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ProfTextField(
                    controller: _qualificationsCtrl,
                    label: 'teachers.form.professional_section'.tr(),
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ProfTextField(
                    controller: _experienceCtrl,
                    label: 'teachers.experience'.tr(),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ProfTextField(
                    controller: _phoneCtrl,
                    label: 'students.form.phone_primary'.tr(),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ProfTextField(
                    controller: _addressCtrl,
                    label: 'students.form.address'.tr(),
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<String>(
                    value: _contractType,
                    decoration: InputDecoration(
                      labelText: 'teachers.contract_type'.tr(),
                      border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.small)),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'permanent',
                        child: Text('teachers.contract.permanent'.tr()),
                      ),
                      DropdownMenuItem(
                        value: 'contract',
                        child: Text('teachers.contract.contract'.tr()),
                      ),
                      DropdownMenuItem(
                        value: 'part_time',
                        child: Text('teachers.contract.part_time'.tr()),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _contractType = v ?? 'permanent'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<String>(
                    value: _status,
                    decoration: InputDecoration(
                      labelText: 'teachers.filter.all'.tr(),
                      border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.small)),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'active',
                        child: Text('teachers.filter.active'.tr()),
                      ),
                      DropdownMenuItem(
                        value: 'on_leave',
                        child: Text('teachers.filter.on_leave'.tr()),
                      ),
                      DropdownMenuItem(
                        value: 'inactive',
                        child: Text('teachers.filter.inactive'.tr()),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _status = v ?? 'active'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  InkWell(
                    onTap: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _joinDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                      );
                      if (d != null) setState(() => _joinDate = d);
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'teachers.join_date'.tr(),
                        border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppRadius.small)),
                        suffixIcon: const Icon(Icons.calendar_today_outlined),
                      ),
                      child: Text(
                        _joinDate != null
                            ? DateFormat.yMMMd().format(_joinDate!)
                            : '—',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _SectionHeader(
              icon: Icons.format_quote_outlined,
              title: 'teachers.bio'.tr(),
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfCard(
              variant: ProfCardVariant.bordered,
              child: ProfTextField(
                controller: _bioCtrl,
                label: 'teachers.bio'.tr(),
                maxLines: 4,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size(double.infinity, 52),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      widget.isEditing ? 'app.save'.tr() : 'teachers.add'.tr(),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: AppSpacing.xs),
        Text(
          title,
          style: AppTextStyles.forLocale(
            context,
            color: Theme.of(context).colorScheme.onSurface,
            size: 16,
            weight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
