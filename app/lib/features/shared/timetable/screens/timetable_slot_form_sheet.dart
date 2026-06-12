import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/features/shared/timetable/data/models/subject_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_conflict_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_slot_model.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';
import 'package:profexcellent/locator.dart';

Future<void> showTimetableSlotFormSheet(
  BuildContext context, {
  required String classId,
  required String academicYear,
  TimetableSlotModel? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      return ChangeNotifierProvider.value(
        value: locator<TimetableProvider>(),
        child: _SlotFormBody(
          classId: classId,
          academicYear: academicYear,
          existing: existing,
        ),
      );
    },
  );
}

class _SlotFormBody extends StatefulWidget {
  const _SlotFormBody({
    required this.classId,
    required this.academicYear,
    this.existing,
  });

  final String classId;
  final String academicYear;
  final TimetableSlotModel? existing;

  @override
  State<_SlotFormBody> createState() => _SlotFormBodyState();
}

class _SlotFormBodyState extends State<_SlotFormBody> {
  int _day = 1;
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 9, minute: 0);
  SubjectModel? _subject;
  String? _teacherId;
  String? _roomId;
  List<TimetableConflictModel> _localConflicts = [];
  bool _validating = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _day = e.dayOfWeek;
      _start = _parseTime(e.startTime);
      _end = _parseTime(e.endTime);
      _teacherId = e.teacherId;
      _roomId = e.roomId;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final p = context.read<TimetableProvider>();
      await p.loadSubjects();
      await p.loadRooms();
      await p.loadStaffPickers();
      if (e != null && p.subjects.isNotEmpty) {
        try {
          _subject = p.subjects.firstWhere((s) => s.id == e.subjectId);
        } catch (_) {}
      }
      if (mounted) setState(() {});
    });
  }

  TimeOfDay _parseTime(String t) {
    final p = t.split(':');
    return TimeOfDay(
      hour: int.tryParse(p[0]) ?? 8,
      minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0,
    );
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  TimetableSlotModel _buildModel() {
    final sub = _subject;
    return TimetableSlotModel(
      id: widget.existing?.id ?? '',
      schoolId: widget.existing?.schoolId ?? '',
      classId: widget.classId,
      subjectId: sub?.id ?? '',
      teacherId: _teacherId,
      roomId: _roomId,
      dayOfWeek: _day,
      startTime: _fmt(_start),
      endTime: _fmt(_end),
      academicYear: widget.academicYear,
      colorHex: sub?.colorHex,
    );
  }

  Future<void> _validate() async {
    setState(() {
      _validating = true;
      _localConflicts = [];
    });
    final p = context.read<TimetableProvider>();
    final list = await p.validateSlot(_buildModel());
    setState(() {
      _localConflicts = list;
      _validating = false;
    });
  }

  String _conflictMessage(TimetableConflictModel c) {
    switch (c.type) {
      case 'teacher_busy':
        return 'timetable.conflict.teacher_busy'.tr();
      case 'room_busy':
        return 'timetable.conflict.room_busy'.tr();
      case 'class_busy':
        return 'timetable.conflict.class_busy'.tr();
      default:
        return c.detail ?? c.type;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<TimetableProvider>();
    final hasConflict = _localConflicts.isNotEmpty;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.sm,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null
                  ? 'timetable.add_slot'.tr()
                  : 'timetable.edit_slot'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface,
                size: 18,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int>(
              value: _day,
              decoration: InputDecoration(labelText: 'timetable.slot.day'.tr()),
              items: [
                DropdownMenuItem(value: 1, child: Text('days.monday'.tr())),
                DropdownMenuItem(value: 2, child: Text('days.tuesday'.tr())),
                DropdownMenuItem(value: 3, child: Text('days.wednesday'.tr())),
                DropdownMenuItem(value: 4, child: Text('days.thursday'.tr())),
                DropdownMenuItem(value: 5, child: Text('days.friday'.tr())),
              ],
              onChanged: (v) => setState(() => _day = v ?? 1),
            ),
            ListTile(
              title: Text('timetable.slot.start_time'.tr()),
              subtitle: Text(_fmt(_start)),
              trailing: const Icon(Icons.schedule),
              onTap: () async {
                final t = await showTimePicker(context: context, initialTime: _start);
                if (t != null) setState(() => _start = t);
              },
            ),
            ListTile(
              title: Text('timetable.slot.end_time'.tr()),
              subtitle: Text(_fmt(_end)),
              trailing: const Icon(Icons.schedule),
              onTap: () async {
                final t = await showTimePicker(context: context, initialTime: _end);
                if (t != null) setState(() => _end = t);
              },
            ),
            DropdownButtonFormField<SubjectModel>(
              value: _subject,
              decoration: InputDecoration(labelText: 'timetable.slot.subject'.tr()),
              items: p.subjects
                  .map(
                    (s) => DropdownMenuItem(
                      value: s,
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: Color(int.tryParse(
                                        s.colorHex.replaceFirst('#', '0xFF')) ??
                                    0xFF4F46E5,
                                  ),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(s.name)),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _subject = v),
            ),
            DropdownButtonFormField<String>(
              value: _teacherId,
              decoration: InputDecoration(labelText: 'timetable.slot.teacher'.tr()),
              items: [
                const DropdownMenuItem<String>(value: null, child: Text('—')),
                ...p.staff.map(
                  (e) => DropdownMenuItem<String>(
                    value: e.id,
                    child: Text(e.name),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _teacherId = v),
            ),
            DropdownButtonFormField<String>(
              value: _roomId,
              decoration: InputDecoration(labelText: 'timetable.slot.room'.tr()),
              items: [
                const DropdownMenuItem<String>(value: null, child: Text('—')),
                ...p.rooms.map(
                  (r) => DropdownMenuItem<String>(
                    value: r.id,
                    child: Text(r.name),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _roomId = v),
            ),
            ProfButton(
              label: 'app.confirm'.tr(),
              variant: ProfButtonVariant.outlined,
              onPressed: _validating || _subject == null ? null : _validate,
            ),
            if (_localConflicts.isNotEmpty)
              ProfCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'timetable.conflict.title'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: AppColors.warning,
                        size: 14,
                        weight: FontWeight.w700,
                      ),
                    ),
                    for (final c in _localConflicts)
                      Text(
                        _conflictMessage(c),
                        style: AppTextStyles.forLocale(
                          context,
                          color: scheme.onSurface,
                          size: 13,
                          weight: FontWeight.w400,
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            ProfButton(
              label: 'app.save'.tr(),
              fullWidth: true,
              onPressed: hasConflict || _subject == null
                  ? null
                  : () async {
                      final model = _buildModel();
                      if (widget.existing != null) {
                        await p.updateSlot(widget.existing!.id, model);
                      } else {
                        await p.addSlot(model);
                      }
                      await p.loadTimetable(
                        classId: widget.classId,
                        academicYear: widget.academicYear,
                      );
                      if (context.mounted) Navigator.pop(context);
                    },
            ),
          ],
        ),
      ),
    );
  }
}
