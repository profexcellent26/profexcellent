import 'package:flutter/material.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_drawer.dart';
import 'services/students_service.dart';

/// Right drawer that posts a new student to `POST /api/teacher/students` and
/// triggers [onCreated] on success so the parent can refresh.
class AddStudentDrawer extends StatefulWidget {
  const AddStudentDrawer({super.key, required this.groupOptions, this.onCreated});

  final List<({int id, String name})> groupOptions;
  final VoidCallback? onCreated;

  @override
  State<AddStudentDrawer> createState() => _AddStudentDrawerState();
}

class _AddStudentDrawerState extends State<AddStudentDrawer> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _parentName = TextEditingController();
  final _parentEmail = TextEditingController();
  final _parentPhone = TextEditingController();
  int? _groupId;
  bool _submitting = false;
  String? _serverError;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _phone.dispose();
    _parentName.dispose();
    _parentEmail.dispose();
    _parentPhone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_groupId == null) {
      setState(() => _serverError = 'Choose a group');
      return;
    }
    setState(() {
      _submitting = true;
      _serverError = null;
    });
    try {
      await sl<StudentsService>().createStudent(CreateStudentRequest(
        prenom: _first.text.trim(),
        nom: _last.text.trim(),
        email: _email.text.trim(),
        telephone: _phone.text.trim(),
        groupeId: _groupId!,
        parentNom: _parentName.text.trim(),
        parentEmail: _parentEmail.text.trim(),
        parentTelephone: _parentPhone.text.trim(),
      ));
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onCreated?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _serverError = e.toString();
      });
    }
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  String? _email_(String? v) {
    if (v == null || v.trim().isEmpty) return 'Required';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+').hasMatch(v.trim());
    return ok ? null : 'Invalid email';
  }

  @override
  Widget build(BuildContext context) {
    return AppRightDrawer(
      title: 'Add student',
      subtitle: 'Creates account and queues a welcome email with login credentials.',
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Create student'),
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Student', style: AppTextStyles.sectionTitle(context)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _first,
                    validator: _required,
                    decoration: const InputDecoration(labelText: 'First name'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _last,
                    validator: _required,
                    decoration: const InputDecoration(labelText: 'Last name'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              validator: _email_,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              key: ValueKey(_groupId),
              initialValue: _groupId,
              decoration: const InputDecoration(labelText: 'Assign to group *'),
              items: [
                for (final g in widget.groupOptions)
                  DropdownMenuItem<int>(value: g.id, child: Text(g.name)),
              ],
              onChanged: (v) => setState(() => _groupId = v),
              validator: (v) => v == null ? 'Required' : null,
            ),
            const SizedBox(height: 24),
            Text('Parent / guardian', style: AppTextStyles.sectionTitle(context)),
            const SizedBox(height: 12),
            TextFormField(controller: _parentName, decoration: const InputDecoration(labelText: 'Parent name')),
            const SizedBox(height: 12),
            TextFormField(controller: _parentEmail, decoration: const InputDecoration(labelText: 'Parent email')),
            const SizedBox(height: 12),
            TextFormField(controller: _parentPhone, decoration: const InputDecoration(labelText: 'Parent phone')),
            if (_serverError != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dangerFg.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_serverError!, style: AppTextStyles.small(context).copyWith(color: AppColors.dangerFg)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
