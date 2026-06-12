import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_chapter_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';

class LmsChapterFormScreen extends StatefulWidget {
  const LmsChapterFormScreen({
    super.key,
    required this.courseId,
    this.chapterId,
  });

  final String courseId;
  final String? chapterId;

  @override
  State<LmsChapterFormScreen> createState() => _LmsChapterFormScreenState();
}

class _LmsChapterFormScreenState extends State<LmsChapterFormScreen> {
  final _title = TextEditingController();
  final _sequence = TextEditingController();
  final _contents = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<LmsAdminProvider>();
      final existing = widget.chapterId != null
          ? prov.chapterById(widget.courseId, widget.chapterId!)
          : null;
      if (existing != null) {
        _title.text = existing.title;
        _sequence.text = '${existing.sequence}';
        _contents.text = '${existing.contentCount}';
        setState(() {});
      } else {
        final list = prov.chaptersForCourse(widget.courseId);
        final nextSeq = list.isEmpty
            ? 1
            : list.map((e) => e.sequence).reduce((a, b) => a > b ? a : b) + 1;
        _sequence.text = '$nextSeq';
        _contents.text = '0';
      }
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _sequence.dispose();
    _contents.dispose();
    super.dispose();
  }

  void _submit() {
    final prov = context.read<LmsAdminProvider>();
    final course = prov.courseById(widget.courseId);
    if (course == null) return;

    final seq = int.tryParse(_sequence.text.trim()) ?? 1;
    final cnt = int.tryParse(_contents.text.trim()) ?? 0;
    if (_title.text.trim().isEmpty) return;

    if (widget.chapterId != null) {
      final existing =
          prov.chapterById(widget.courseId, widget.chapterId!);
      if (existing == null) return;
      prov.updateChapter(
        widget.courseId,
        widget.chapterId!,
        existing.copyWith(
          title: _title.text.trim(),
          sequence: seq,
          contentCount: cnt,
        ),
      );
    } else {
      prov.addChapter(
        LmsChapterModel(
          id: '',
          courseId: widget.courseId,
          title: _title.text.trim(),
          sequence: seq,
          contentCount: cnt,
        ),
      );
    }
    if (mounted) {
      context.go('/admin/lms/courses/${widget.courseId}/chapters');
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LmsAdminProvider>();
    final course = prov.courseById(widget.courseId);
    final isEdit = widget.chapterId != null;

    if (course == null) {
      return Scaffold(
        appBar: AppBar(title: Text('lms.chapters.title'.tr())),
        body: Center(child: Text('lms.chapters.course_not_found'.tr())),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit
              ? 'lms.chapters.form.edit_title'.tr()
              : 'lms.chapters.form.new_title'.tr(),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(
            '/admin/lms/courses/${widget.courseId}/chapters',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            course.title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _title,
            decoration: InputDecoration(
              labelText: 'lms.chapters.form.chapter_title'.tr(),
              hintText: 'lms.chapters.form.chapter_title_hint'.tr(),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _sequence,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'lms.chapters.form.sequence'.tr(),
              hintText: 'lms.chapters.form.sequence_hint'.tr(),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _contents,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'lms.chapters.form.content_count'.tr(),
              hintText: 'lms.chapters.form.content_count_hint'.tr(),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(
              isEdit
                  ? 'lms.chapters.form.save'.tr()
                  : 'lms.chapters.form.create'.tr(),
            ),
          ),
        ],
      ),
    );
  }
}
