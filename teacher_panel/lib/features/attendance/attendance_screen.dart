import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/avatar_initials.dart';
import '../../core/widgets/screen_header.dart';
import '../groups/services/groups_service.dart';
import '../students/services/students_service.dart';
import 'controllers/attendance_screen_controller.dart';
import 'services/attendance_service.dart';

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AttendanceScreenController>(
      create: (_) => AttendanceScreenController(
        sl<GroupsService>(),
        sl<StudentsService>(),
        sl<AttendanceService>(),
      )..loadData(),
      child: const _AttendanceView(),
    );
  }
}

class _AttendanceView extends StatelessWidget {
  const _AttendanceView();

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AttendanceScreenController>();

    int present = 0, late = 0, absent = 0;
    for (final s in ctrl.students) {
      switch (ctrl.statusByStudentId[s.id] ?? SheetAttStatus.present) {
        case SheetAttStatus.present:
          present++;
        case SheetAttStatus.late:
          late++;
        case SheetAttStatus.absent:
          absent++;
      }
    }

    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeader(
            title: 'Attendance',
            actions: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<int?>(
                  // ignore: deprecated_member_use
                  value: ctrl.selectedGroupId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Group'),
                  items: [
                    for (final g in ctrl.groupChoices)
                      DropdownMenuItem<int?>(
                        value: g.id,
                        child: Text(g.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: ctrl.groupChoices.isEmpty
                      ? null
                      : (v) {
                          final c = context.read<AttendanceScreenController>();
                          c.setGroup(v);
                        },
                ),
              ),
              SizedBox(
                width: 200,
                child: InkWell(
                  onTap: () async {
                    final c = context.read<AttendanceScreenController>();
                    final picked = await showDatePicker(
                      context: context,
                      firstDate: DateTime(DateTime.now().year - 1),
                      lastDate: DateTime(DateTime.now().year + 1),
                      initialDate: ctrl.sessionDate,
                    );
                    if (picked != null && context.mounted) {
                      c.setDate(picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: AppDecorations.controlRadius,
                      color: AppColors.surface,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            DateFormat.yMMMMd().format(ctrl.sessionDate),
                            style: AppTextStyles.body(context),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (ctrl.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(ctrl.error!, style: TextStyle(color: AppColors.dangerFg, fontSize: 13)),
            ),
          const SizedBox(height: 20),
          if (ctrl.isLoading && ctrl.students.isEmpty)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (ctrl.students.isEmpty)
            Expanded(child: Center(child: Text('Select a group with students.', style: AppTextStyles.muted(context))))
          else
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      decoration: AppDecorations.card(),
                      child: Column(
                        children: [
                          const _AttHeader(),
                          const Divider(height: 1),
                          Expanded(
                            child: ListView.builder(
                              itemCount: ctrl.students.length,
                              itemBuilder: (_, i) {
                                final s = ctrl.students[i];
                                final st = ctrl.statusByStudentId[s.id] ?? SheetAttStatus.present;
                                return Column(
                                  children: [
                                    if (i > 0) const Divider(height: 1),
                                    _AttRow(
                                      name: s.fullName,
                                      status: st,
                                      onChange: (nv) => context.read<AttendanceScreenController>().setStatus(s.id, nv),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$present present · $late late · $absent absent',
                          style: AppTextStyles.small(context),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: ctrl.saving || ctrl.selectedGroupId == null
                            ? null
                            : () async {
                                final c = context.read<AttendanceScreenController>();
                                await c.save();
                                if (!context.mounted) return;
                                final messenger = ScaffoldMessenger.of(context);
                                if (c.error != null) {
                                  messenger.showSnackBar(SnackBar(content: Text(c.error!)));
                                } else {
                                  messenger.showSnackBar(const SnackBar(content: Text('Présence enregistrée')));
                                }
                              },
                        icon: ctrl.saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.save_outlined, size: 16),
                        label: const Text('Save attendance'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AttHeader extends StatelessWidget {
  const _AttHeader();

  @override
  Widget build(BuildContext context) {
    final s = AppTextStyles.muted(context).copyWith(fontWeight: FontWeight.w500);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('Student', style: s)),
          Expanded(flex: 5, child: Center(child: Text('Status', style: s))),
          Expanded(flex: 3, child: Text('Note', style: s)),
        ],
      ),
    );
  }
}

class _AttRow extends StatelessWidget {
  const _AttRow({required this.name, required this.status, required this.onChange});

  final String name;
  final SheetAttStatus status;
  final ValueChanged<SheetAttStatus> onChange;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Row(
              children: [
                AvatarInitials(name: name, tintKey: name),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(name, style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 5,
            child: Center(
              child: _StatusToggle(status: status, onChange: onChange),
            ),
          ),
          const Expanded(
            flex: 3,
            child: TextField(
              decoration: InputDecoration(hintText: 'Optional note'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusToggle extends StatelessWidget {
  const _StatusToggle({required this.status, required this.onChange});
  final SheetAttStatus status;
  final ValueChanged<SheetAttStatus> onChange;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      children: [
        _toggle(context, label: 'Present', tone: _Tone.success, active: status == SheetAttStatus.present, onTap: () => onChange(SheetAttStatus.present)),
        _toggle(context, label: 'Late', tone: _Tone.warning, active: status == SheetAttStatus.late, onTap: () => onChange(SheetAttStatus.late)),
        _toggle(context, label: 'Absent', tone: _Tone.danger, active: status == SheetAttStatus.absent, onTap: () => onChange(SheetAttStatus.absent)),
      ],
    );
  }

  Widget _toggle(BuildContext context, {required String label, required _Tone tone, required bool active, required VoidCallback onTap}) {
    final p = switch (tone) {
      _Tone.success => (bg: AppColors.successBg, fg: AppColors.successFg),
      _Tone.warning => (bg: AppColors.warningBg, fg: AppColors.warningFg),
      _Tone.danger => (bg: AppColors.dangerBg, fg: AppColors.dangerFg),
    };
    return InkWell(
      borderRadius: AppDecorations.controlRadius,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? p.bg : AppColors.surface,
          border: Border.all(color: active ? p.fg : AppColors.border),
          borderRadius: AppDecorations.controlRadius,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? p.fg : AppColors.textSecondary,
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

enum _Tone { success, warning, danger }
