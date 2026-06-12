import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/exams/data/models/exam_model.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/features/shared/timetable/data/models/room_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/subject_model.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';

class ExamFormScreen extends StatefulWidget {
  const ExamFormScreen({
    super.key,
    this.examId,
  });

  final String? examId;

  @override
  State<ExamFormScreen> createState() => _ExamFormScreenState();
}

class _ExamFormScreenState extends State<ExamFormScreen> {
  final _nameCtrl = TextEditingController();
  String _type = 'exam';
  ClassModel? _class;
  SubjectModel? _subject;
  RoomModel? _room;
  DateTime _date = DateTime.now();
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  final _durationCtrl = TextEditingController(text: '60');
  final _maxScoreCtrl = TextEditingController(text: '20');
  final _weightCtrl = TextEditingController(text: '100');
  String? _periodId;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _durationCtrl.dispose();
    _maxScoreCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final sp = context.read<StudentProvider>();
      final tp = context.read<TimetableProvider>();
      final ep = context.read<ExamProvider>();
      if (sp.classes.isEmpty) await sp.loadClasses();
      await tp.loadSubjects();
      await tp.loadRooms();
      await ep.loadPeriods();
      if (ep.periods.isNotEmpty) {
        _periodId = ep.periods.firstWhere(
          (p) => p.isActive,
          orElse: () => ep.periods.first,
        ).id;
      }
      if (mounted) setState(() {});
    });
  }

  Future<void> _save() async {
    final c = _class;
    final s = _subject;
    final pid = _periodId;
    if (c == null || s == null || pid == null || pid.isEmpty) return;
    final ep = context.read<ExamProvider>();
    final exam = ExamModel(
      id: widget.examId ?? '',
      classId: c.id,
      subjectId: s.id,
      academicPeriodId: pid,
      name: _nameCtrl.text.trim().isEmpty ? s.name : _nameCtrl.text.trim(),
      type: _type,
      date: _date.toIso8601String().split('T').first,
      startTime:
          '${_start.hour.toString().padLeft(2, '0')}:${_start.minute.toString().padLeft(2, '0')}:00',
      roomId: _room?.id,
      durationMinutes: int.tryParse(_durationCtrl.text) ?? 60,
      maxScore: double.tryParse(_maxScoreCtrl.text) ?? 20,
      weightPercentage: double.tryParse(_weightCtrl.text) ?? 100,
      status: 'scheduled',
    );
    if (widget.examId != null) {
      await ep.updateExam(widget.examId!, exam);
    } else {
      await ep.createExam(exam);
    }
    if (mounted && ep.errorKey == null) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<StudentProvider>();
    final tp = context.watch<TimetableProvider>();
    final ep = context.watch<ExamProvider>();

    return Scaffold(
      appBar: AppBar(title: Text('exams.schedule'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ProfTextField(
            label: 'subjects.name'.tr(),
            controller: _nameCtrl,
            hint: 'exams.form.subject'.tr(),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'exams.form.type'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 14,
              weight: FontWeight.w600,
            ),
          ),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'exam', label: Text('exams.type.exam'.tr())),
              ButtonSegment(value: 'quiz', label: Text('exams.type.quiz'.tr())),
              ButtonSegment(
                value: 'homework',
                label: Text('exams.type.homework'.tr()),
              ),
              ButtonSegment(value: 'oral', label: Text('exams.type.oral'.tr())),
              ButtonSegment(
                value: 'project',
                label: Text('exams.type.project'.tr()),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (v) => setState(() => _type = v.first),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<ClassModel>(
            value: _class,
            decoration: InputDecoration(
              labelText: 'exams.form.class'.tr(),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.medium),
              ),
            ),
            items: sp.classes
                .map(
                  (c) => DropdownMenuItem(
                    value: c,
                    child: Text(c.displayName),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _class = v),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<SubjectModel>(
            value: _subject,
            decoration: InputDecoration(
              labelText: 'exams.form.subject'.tr(),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.medium),
              ),
            ),
            items: tp.subjects
                .map(
                  (s) => DropdownMenuItem(
                    value: s,
                    child: Text(s.name),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _subject = v),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            value: _periodId,
            decoration: InputDecoration(
              labelText: 'exams.form.period'.tr(),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.medium),
              ),
            ),
            items: ep.periods
                .map(
                  (p) => DropdownMenuItem(
                    value: p.id,
                    child: Text(p.name),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _periodId = v),
          ),
          const SizedBox(height: AppSpacing.md),
          ProfButton(
            label: '${'exams.form.date'.tr()}: ${_date.toIso8601String().split('T').first}',
            variant: ProfButtonVariant.secondary,
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(_date.year - 1),
                lastDate: DateTime(_date.year + 2),
              );
              if (picked != null) setState(() => _date = picked);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          ProfButton(
            label:
                '${'exams.form.time'.tr()}: ${MaterialLocalizations.of(context).formatTimeOfDay(_start, alwaysUse24HourFormat: true)}',
            variant: ProfButtonVariant.secondary,
            onPressed: () async {
              final t = await showTimePicker(
                context: context,
                initialTime: _start,
              );
              if (t != null) setState(() => _start = t);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<RoomModel>(
            value: _room,
            decoration: InputDecoration(
              labelText: 'exams.form.room'.tr(),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.medium),
              ),
            ),
            items: [
              const DropdownMenuItem<RoomModel>(
                value: null,
                child: Text('—'),
              ),
              ...tp.rooms.map(
                (r) => DropdownMenuItem(
                  value: r,
                  child: Text(r.name),
                ),
              ),
            ],
            onChanged: (v) => setState(() => _room = v),
          ),
          ProfTextField(
            label: 'exams.form.duration'.tr(),
            controller: _durationCtrl,
            keyboardType: TextInputType.number,
          ),
          ProfTextField(
            label: 'exams.form.max_score'.tr(),
            controller: _maxScoreCtrl,
            keyboardType: TextInputType.number,
          ),
          ProfTextField(
            label: 'exams.form.weight'.tr(),
            controller: _weightCtrl,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: AppSpacing.lg),
          ProfButton(
            label: 'app.save'.tr(),
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
