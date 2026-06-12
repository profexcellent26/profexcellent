import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/classroom/data/models/lesson_model.dart';
import 'package:profexcellent/features/shared/classroom/providers/classroom_provider.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

/// Create / edit a lesson. Accessible to teacher & school_admin.
class LessonFormScreen extends StatefulWidget {
  const LessonFormScreen({super.key, this.lesson});

  final LessonModel? lesson;

  @override
  State<LessonFormScreen> createState() => _LessonFormScreenState();
}

class _LessonFormScreenState extends State<LessonFormScreen> {
  final _form = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _pdfCtrl = TextEditingController();
  final _videoCtrl = TextEditingController();
  ClassModel? _selectedClass;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final l = widget.lesson;
    if (l != null) {
      _titleCtrl.text = l.title;
      _descCtrl.text = l.description ?? '';
      _pdfCtrl.text = l.pdfUrl ?? '';
      _videoCtrl.text = l.videoUrl ?? '';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final sp = context.read<StudentProvider>();
      if (sp.classes.isEmpty) await sp.loadClasses();
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _pdfCtrl.dispose();
    _videoCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_selectedClass == null && widget.lesson == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner une classe.')),
      );
      return;
    }
    setState(() => _saving = true);
    final cp = context.read<ClassroomProvider>();
    try {
      if (widget.lesson == null) {
        await cp.createLesson(
          classId: _selectedClass!.id,
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          pdfUrl: _pdfCtrl.text.trim(),
          videoUrl: _videoCtrl.text.trim(),
        );
      } else {
        await cp.updateLesson(
          lessonId: widget.lesson!.id,
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          pdfUrl: _pdfCtrl.text.trim(),
          videoUrl: _videoCtrl.text.trim(),
        );
      }
      if (mounted) {
        ProfSnackbar.show(context,
            variant: ProfSnackbarVariant.success,
            message: 'classroom.lesson_saved'.tr());
        await cp.loadLessons();
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        ProfSnackbar.show(context,
            variant: ProfSnackbarVariant.error,
            message: 'classroom.errors.save_failed'.tr());
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<StudentProvider>();
    final isEdit = widget.lesson != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit
            ? 'classroom.edit_lesson'.tr()
            : 'classroom.new_lesson'.tr()),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                  labelText: 'classroom.lesson_title'.tr(),
                  border: const OutlineInputBorder()),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Requis' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            if (!isEdit) ...[
              DropdownButtonFormField<ClassModel>(
                value: _selectedClass,
                decoration: InputDecoration(
                    labelText: 'classroom.class'.tr(),
                    border: const OutlineInputBorder()),
                items: sp.classes
                    .map((c) => DropdownMenuItem(
                          value: c,
                          child: Text(c.name),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _selectedClass = v),
                validator: (v) => v == null ? 'Requis' : null,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                  labelText: 'classroom.description'.tr(),
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _pdfCtrl,
              decoration: InputDecoration(
                  labelText: 'classroom.pdf_url'.tr(),
                  hintText: 'https://…',
                  prefixIcon: const Icon(Icons.picture_as_pdf_outlined),
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _videoCtrl,
              decoration: InputDecoration(
                  labelText: 'classroom.video_url'.tr(),
                  hintText: 'https://…',
                  prefixIcon: const Icon(Icons.videocam_outlined),
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text('classroom.save'.tr()),
            ),
          ],
        ),
      ),
    );
  }
}

