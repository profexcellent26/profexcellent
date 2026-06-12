import 'package:flutter/material.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_drawer.dart';
import 'services/courses_service.dart';

class NewCourseDrawer extends StatefulWidget {
  const NewCourseDrawer({super.key, required this.groupOptions, this.onCreated});

  final List<({int id, String name})> groupOptions;
  final VoidCallback? onCreated;

  @override
  State<NewCourseDrawer> createState() => _NewCourseDrawerState();
}

class _NewCourseDrawerState extends State<NewCourseDrawer> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  String? _subject;
  final Set<int> _groups = {};
  bool _submitting = false;
  String? _serverError;

  static const _subjects = ['Mathematics', 'Physics', 'Chemistry', 'SVT', 'French', 'Arabic', 'English', 'History'];

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_subject == null) {
      setState(() => _serverError = 'Choose a subject');
      return;
    }
    if (_groups.isEmpty) {
      setState(() => _serverError = 'Assign at least one group');
      return;
    }
    setState(() {
      _submitting = true;
      _serverError = null;
    });
    try {
      await sl<CoursesService>().createCourse(CreateCourseRequest(
        titre: _title.text.trim(),
        matiere: _subject!,
        description: _description.text.trim(),
        groupeIds: _groups.toList(growable: false),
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

  @override
  Widget build(BuildContext context) {
    return AppRightDrawer(
      title: 'New course',
      subtitle: 'POST /api/teacher/courses',
      actions: [
        TextButton(onPressed: _submitting ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Create course'),
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _title,
              validator: (v) => (v == null || v.trim().length < 2) ? 'Title is required' : null,
              decoration: const InputDecoration(labelText: 'Course title'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey(_subject),
              initialValue: _subject,
              decoration: const InputDecoration(labelText: 'Subject'),
              items: [for (final s in _subjects) DropdownMenuItem(value: s, child: Text(s))],
              onChanged: (v) => setState(() => _subject = v),
            ),
            const SizedBox(height: 16),
            Text('Assign to groups', style: AppTextStyles.sectionTitle(context)),
            const SizedBox(height: 8),
            if (widget.groupOptions.isEmpty)
              Text('No groups available — create a group first.', style: AppTextStyles.muted(context))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final g in widget.groupOptions)
                    FilterChip(
                      label: Text(g.name, style: AppTextStyles.small(context)),
                      selected: _groups.contains(g.id),
                      onSelected: (sel) => setState(() {
                        if (sel) {
                          _groups.add(g.id);
                        } else {
                          _groups.remove(g.id);
                        }
                      }),
                    ),
                ],
              ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Description', alignLabelWithHint: true),
            ),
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
