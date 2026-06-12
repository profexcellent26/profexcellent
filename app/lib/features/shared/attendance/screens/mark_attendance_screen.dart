import 'package:confetti/confetti.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/attendance/data/models/attendance_statistics_model.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';

class _RowState {
  _RowState({
    required this.status,
    this.arrival,
    this.excuse = '',
  });

  String status;
  TimeOfDay? arrival;
  String excuse;
}

/// Teacher — take attendance for a class.
class MarkAttendanceScreen extends StatefulWidget {
  const MarkAttendanceScreen({
    super.key,
    this.initialClassId,
  });

  final String? initialClassId;

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  late DateTime _date;
  ClassModel? _class;
  final Map<String, _RowState> _edits = {};
  final Map<String, TextEditingController> _excuseControllers = {};
  late ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _date = DateTime.now();
    _confetti = ConfettiController(duration: const Duration(milliseconds: 900));
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final sp = context.read<StudentProvider>();
      if (sp.classes.isEmpty) {
        await sp.loadClasses();
      }
      if (mounted && widget.initialClassId != null) {
        try {
          _class = sp.classes
              .firstWhere((c) => c.id == widget.initialClassId);
        } catch (_) {}
      }
      if (mounted && _class != null) {
        await _reload();
      }
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    for (final c in _excuseControllers.values) {
      c.dispose();
    }
    _confetti.dispose();
    super.dispose();
  }

  String get _dateIso => DateFormat('yyyy-MM-dd').format(_date);

  Future<void> _reload() async {
    final c = _class;
    if (c == null) return;
    final ap = context.read<AttendanceProvider>();
    await ap.loadClassAttendance(c.id, _dateIso);
    _edits.clear();
    for (final row in ap.classRows) {
      final st = row.record?.status ?? 'present';
      final ex = row.record?.excuseReason ?? '';
      _edits[row.studentId] = _RowState(
        status: st,
        arrival: row.record?.arrivalTime != null
            ? _parseTime(row.record!.arrivalTime!)
            : null,
        excuse: ex,
      );
      _excuseControllers[row.studentId]?.dispose();
      _excuseControllers[row.studentId] = TextEditingController(text: ex);
    }
    if (mounted) setState(() {});
  }

  TimeOfDay _parseTime(String t) {
    final p = t.split(':');
    return TimeOfDay(
      hour: int.tryParse(p[0]) ?? 8,
      minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0,
    );
  }

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';

  Future<void> _ensureSession() async {
    final c = _class;
    if (c == null) return;
    final ap = context.read<AttendanceProvider>();
    await ap.openSession(c.id, _dateIso);
    if (ap.activeSession != null && mounted) {
      await _reload();
    } else if (mounted && ap.errorKey != null) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: ap.errorKey!.tr(),
      );
    }
  }

  void _markAllPresent() {
    for (final id in _edits.keys.toList()) {
      _edits[id] = _RowState(status: 'present');
    }
    setState(() {});
  }

  Future<void> _submit() async {
    final c = _class;
    final ap = context.read<AttendanceProvider>();
    final session = ap.activeSession;
    if (c == null || session == null) return;

    final ok = await ProfDialog.show<bool>(
      context,
      variant: ProfDialogVariant.confirm,
      title: 'attendance.confirm.title'.tr(),
      message: 'attendance.confirm.message'.tr(),
      confirmLabel: 'app.confirm'.tr(),
      cancelLabel: 'app.cancel'.tr(),
    );
    if (ok != true || !mounted) return;

    final records = <Map<String, dynamic>>[];
    for (final row in ap.classRows) {
      final e = _edits[row.studentId];
      if (e == null) continue;
      final excuse = _excuseControllers[row.studentId]?.text ?? e.excuse;
      records.add({
        'student_id': row.studentId,
        'status': e.status,
        if (e.status == 'late' && e.arrival != null)
          'arrival_time': _fmtTime(e.arrival!),
        if (e.status == 'excused' && excuse.isNotEmpty) 'excuse': excuse,
      });
    }

    final n = await ap.markAttendance(session.id, records);
    if (!mounted) return;

    if (ap.state == AttendanceUiState.error && ap.errorKey != null) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: ap.errorKey!.tr(),
      );
      return;
    }

    await ap.cacheDayStatuses(
      isoDate: _dateIso,
      studentIdToStatus: [
        for (final row in ap.classRows)
          if (_edits[row.studentId] != null)
            MapEntry(row.studentId, _edits[row.studentId]!.status),
      ],
    );

    _confetti.play();
    ProfSnackbar.show(
      context,
      variant: ProfSnackbarVariant.success,
      message: 'attendance.success.marked'.tr(),
    );
    if (n > 0 && mounted) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.info,
        message: 'attendance.notification_sent'.tr(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<StudentProvider>();
    final ap = context.watch<AttendanceProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(title: Text('attendance.mark'.tr())),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<ClassModel>(
                      value: _class,
                      decoration: InputDecoration(
                        labelText: 'attendance.select_class'.tr(),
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
                      onChanged: (v) {
                        setState(() => _class = v);
                        if (v != null) _reload();
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ProfButton(
                      label: DateFormat.yMMMd(context.locale.toString())
                          .format(_date),
                      variant: ProfButtonVariant.secondary,
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _date,
                          firstDate: DateTime(_date.year - 1),
                          lastDate: DateTime(_date.year + 1),
                        );
                        if (picked != null) {
                          setState(() => _date = picked);
                          if (_class != null) await _reload();
                        }
                      },
                    ),
                  ],
                ),
              ),
              if (_class == null)
                Expanded(
                  child: ProfEmptyState(
                    icon: Icons.class_outlined,
                    title: 'attendance.select_class'.tr(),
                    subtitle: 'app.empty.subtitle'.tr(),
                  ),
                )
              else if (ap.state == AttendanceUiState.loading)
                const Expanded(
                  child: ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem),
                )
              else if (ap.state == AttendanceUiState.error && ap.classRows.isEmpty)
                Expanded(
                  child: Center(
                    child: Text((ap.errorKey ?? 'app.error.generic').tr()),
                  ),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: ProfButton(
                    label: 'attendance.mark_all_present'.tr(),
                    variant: ProfButtonVariant.secondary,
                    onPressed: _markAllPresent,
                  ),
                ),
                if (ap.activeSession == null)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: ProfButton(
                      label: 'attendance.session.open'.tr(),
                      onPressed: _ensureSession,
                    ),
                  ),
                _SummaryChips(
                  rows: ap.classRows,
                  edits: _edits,
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: ap.classRows.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, i) {
                      final row = ap.classRows[i];
                      final e = _edits[row.studentId] ?? _RowState(status: 'present');
                      _edits[row.studentId] = e;
                      final initials =
                          '${row.firstName.isNotEmpty ? row.firstName[0] : ''}'
                          '${row.lastName.isNotEmpty ? row.lastName[0] : ''}';
                      final excuseCtrl = _excuseControllers[row.studentId] ??
                          TextEditingController();
                      _excuseControllers[row.studentId] = excuseCtrl;
                      return ProfCard(
                        variant: ProfCardVariant.bordered,
                        padding: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ProfAvatar(
                                    imageUrl: row.photoUrl,
                                    initials: initials.toUpperCase(),
                                    size: ProfAvatarSize.medium,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      row.fullName,
                                      style: AppTextStyles.forLocale(
                                        context,
                                        color: scheme.onSurface,
                                        size: 16,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  _StatusChip(
                                    label: 'attendance.status.present'.tr(),
                                    selected: e.status == 'present',
                                    color: AppColors.success,
                                    onTap: () => setState(() => e.status = 'present'),
                                  ),
                                  _StatusChip(
                                    label: 'attendance.status.absent'.tr(),
                                    selected: e.status == 'absent',
                                    color: AppColors.error,
                                    onTap: () => setState(() => e.status = 'absent'),
                                  ),
                                  _StatusChip(
                                    label: 'attendance.status.late'.tr(),
                                    selected: e.status == 'late',
                                    color: AppColors.warning,
                                    onTap: () => setState(() => e.status = 'late'),
                                  ),
                                  _StatusChip(
                                    label: 'attendance.status.excused'.tr(),
                                    selected: e.status == 'excused',
                                    color: AppColors.secondary,
                                    onTap: () =>
                                        setState(() => e.status = 'excused'),
                                  ),
                                ],
                              ),
                              if (e.status == 'late') ...[
                                const SizedBox(height: AppSpacing.sm),
                                ProfButton(
                                  label: e.arrival != null
                                      ? _fmtTime(e.arrival!)
                                      : 'attendance.arrival_time'.tr(),
                                  variant: ProfButtonVariant.secondary,
                                  onPressed: () async {
                                    final t = await showTimePicker(
                                      context: context,
                                      initialTime: e.arrival ?? TimeOfDay.now(),
                                    );
                                    if (t != null) {
                                      setState(() => e.arrival = t);
                                    }
                                  },
                                ),
                              ],
                              if (e.status == 'excused') ...[
                                const SizedBox(height: AppSpacing.sm),
                                ProfTextField(
                                  label: 'attendance.excuse_reason'.tr(),
                                  controller: excuseCtrl,
                                  onChanged: (v) => e.excuse = v,
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (ap.activeSession != null)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: ProfButton(
                      label: 'attendance.submit'.tr(),
                      onPressed: ap.classRows.isEmpty ? null : _submit,
                    ),
                  ),
              ],
            ],
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confetti,
            blastDirectionality: BlastDirectionality.explosive,
            emissionFrequency: 0.08,
            numberOfParticles: 18,
            maxBlastForce: 28,
            minBlastForce: 8,
            gravity: 0.2,
          ),
        ),
      ],
    );
  }
}

class _SummaryChips extends StatelessWidget {
  const _SummaryChips({
    required this.rows,
    required this.edits,
  });

  final List<ClassAttendanceStudentRow> rows;
  final Map<String, _RowState> edits;

  @override
  Widget build(BuildContext context) {
    int c(String s) =>
        rows.where((r) => (edits[r.studentId]?.status ?? 'present') == s).length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Wrap(
        spacing: AppSpacing.xs,
        children: [
          _SummaryPill(
            child: Text(
              'attendance.summary.present_count'
                  .tr(namedArgs: {'count': '${c('present')}'}),
            ),
          ),
          _SummaryPill(
            child: Text(
              'attendance.summary.absent_count'
                  .tr(namedArgs: {'count': '${c('absent')}'}),
            ),
          ),
          _SummaryPill(
            child: Text(
              'attendance.summary.late_count'
                  .tr(namedArgs: {'count': '${c('late')}'}),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: DefaultTextStyle(
        style: AppTextStyles.forLocale(
          context,
          color: Theme.of(context).colorScheme.onSurface,
          size: 12,
          weight: FontWeight.w500,
        ),
        child: child,
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color.withValues(alpha: 0.2) : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.small),
            border: Border.all(
              color: selected ? color : AppColors.outlineLight,
              width: selected ? 2 : 1,
            ),
          ),
          child: Text(
            label,
            style: AppTextStyles.forLocale(
              context,
              color: selected ? color : Theme.of(context).colorScheme.onSurface,
              size: 12,
              weight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
