import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_drawer.dart';
import 'services/students_service.dart';

/// Read-mostly drawer showing the full profile of a [StudentDto] with the
/// future hooks the spec calls for (attendance & grade history charts, parent
/// messages). Mini-charts use placeholder series until the corresponding
/// history endpoint is wired in a future PR.
class StudentDetailDrawer extends StatefulWidget {
  const StudentDetailDrawer({super.key, required this.student});

  final StudentDto student;

  @override
  State<StudentDetailDrawer> createState() => _StudentDetailDrawerState();
}

class _StudentDetailDrawerState extends State<StudentDetailDrawer> {
  List<double> _flatSeries(double? v, int n, double maxY) {
    if (v == null) {
      return const [];
    }
    return List<double>.filled(n, v.clamp(0, maxY));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    return AppRightDrawer(
      title: s.fullName,
      subtitle: 'Student #${s.id}',
      width: 440,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                child: Text(s.initials),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.email, style: AppTextStyles.body(context)),
                    Text(s.phone.isEmpty ? '—' : s.phone, style: AppTextStyles.muted(context)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Groups', style: AppTextStyles.sectionTitle(context)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final g in s.groups)
                Chip(label: Text(g.name, style: AppTextStyles.small(context))),
            ],
          ),
          const SizedBox(height: 24),
          Text('Attendance (last 10 sessions)', style: AppTextStyles.sectionTitle(context)),
          const SizedBox(height: 8),
          if (_flatSeries(s.attendancePct, 10, 100).isEmpty)
            Text('No session history loaded yet.', style: AppTextStyles.muted(context))
          else
            _MiniBars(values: _flatSeries(s.attendancePct, 10, 100), maxY: 100, suffix: '%'),
          const SizedBox(height: 4),
          Text(
            s.attendancePct == null ? '—' : 'Average ${s.attendancePct!.toStringAsFixed(0)}%',
            style: AppTextStyles.small(context),
          ),
          const SizedBox(height: 24),
          Text('Grades (last 5 exams)', style: AppTextStyles.sectionTitle(context)),
          const SizedBox(height: 8),
          if (_flatSeries(s.avgGrade, 5, 20).isEmpty)
            Text('No grade history loaded yet.', style: AppTextStyles.muted(context))
          else
            _MiniBars(values: _flatSeries(s.avgGrade, 5, 20), maxY: 20, suffix: ''),
          const SizedBox(height: 4),
          Text(
            s.avgGrade == null ? '—' : 'Average ${s.avgGrade!.toStringAsFixed(1)} / 20',
            style: AppTextStyles.small(context),
          ),
          const SizedBox(height: 24),
          Text('Recent messages from parent', style: AppTextStyles.sectionTitle(context)),
          const SizedBox(height: 8),
          Text('No messages loaded for this student.', style: AppTextStyles.muted(context)),
        ],
      ),
    );
  }
}

class _MiniBars extends StatelessWidget {
  const _MiniBars({required this.values, required this.maxY, required this.suffix});

  final List<double> values;
  final double maxY;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final v in values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: SizedBox(height: 8 + (v / maxY) * 56),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

