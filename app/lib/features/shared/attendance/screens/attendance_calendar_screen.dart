import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';

/// Student / parent — month heatmap + stats.
class AttendanceCalendarScreen extends StatefulWidget {
  const AttendanceCalendarScreen({
    super.key,
    required this.studentId,
  });

  final String studentId;

  @override
  State<AttendanceCalendarScreen> createState() =>
      _AttendanceCalendarScreenState();
}

class _AttendanceCalendarScreenState extends State<AttendanceCalendarScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _month = DateTime(n.year, n.month);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final p = context.read<AttendanceProvider>();
    await p.loadStudentCalendar(widget.studentId, _month.month, _month.year);
    await p.loadStudentStatistics(widget.studentId);
    if (mounted) setState(() {});
  }

  Color _colorForStatus(String s) {
    switch (s) {
      case 'present':
        return AppColors.success;
      case 'absent':
        return AppColors.error;
      case 'late':
        return AppColors.warning;
      case 'excused':
        return AppColors.secondary;
      default:
        return AppColors.outlineLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ap = context.watch<AttendanceProvider>();
    final stats = ap.studentStats;
    final scheme = Theme.of(context).colorScheme;
    final dayMap = {
      for (final d in ap.calendarDays) d.date: d.status,
    };

    return Scaffold(
      appBar: AppBar(title: Text('attendance.calendar.title'.tr())),
      body: ap.state == AttendanceUiState.loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
          : ap.state == AttendanceUiState.error && ap.calendarDays.isEmpty
              ? Center(child: Text((ap.errorKey ?? 'app.error.generic').tr()))
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _month = DateTime(_month.year, _month.month - 1);
                            });
                            _load();
                          },
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Text(
                          DateFormat.yMMMM(context.locale.toString())
                              .format(_month),
                          style: AppTextStyles.forLocale(
                            context,
                            color: scheme.onSurface,
                            size: 16,
                            weight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _month = DateTime(_month.year, _month.month + 1);
                            });
                            _load();
                          },
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (ap.calendarDays.isEmpty)
                      ProfEmptyState(
                        icon: Icons.calendar_month_outlined,
                        title: 'app.empty.title'.tr(),
                        subtitle: 'app.empty.subtitle'.tr(),
                      )
                    else
                      _MonthGrid(
                        month: _month,
                        dayMap: dayMap,
                        colorFor: _colorForStatus,
                      ),
                    if (stats != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      if (stats.belowThreshold)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.12),
                            borderRadius:
                                BorderRadius.circular(AppRadius.medium),
                          ),
                          child: Text(
                            'attendance.threshold.alert'.tr(),
                            style: AppTextStyles.forLocale(
                              context,
                              color: AppColors.error,
                              size: 14,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.md),
                      _StatRow(
                        label: 'attendance.statistics.rate'.tr(),
                        value: '${stats.presentPct.toStringAsFixed(0)}%',
                      ),
                      _StatRow(
                        label: 'attendance.statistics.total_absent'.tr(),
                        value: '${stats.absentPct.toStringAsFixed(0)}%',
                      ),
                      _StatRow(
                        label: 'attendance.statistics.total_late'.tr(),
                        value: '${stats.latePct.toStringAsFixed(0)}%',
                      ),
                      _StatRow(
                        label: 'attendance.statistics.trend'.tr(),
                        value: stats.trend == 'up'
                            ? 'gradebook.trend.up'.tr()
                            : stats.trend == 'down'
                                ? 'gradebook.trend.down'.tr()
                                : 'gradebook.trend.stable'.tr(),
                      ),
                    ],
                  ],
                ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTextStyles.forLocale(
              context,
              color: scheme.onSurface.withValues(alpha: 0.8),
              size: 14,
              weight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: AppTextStyles.forLocale(
              context,
              color: scheme.onSurface,
              size: 15,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.dayMap,
    required this.colorFor,
  });

  final DateTime month;
  final Map<String, String> dayMap;
  final Color Function(String) colorFor;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month);
    final next = DateTime(month.year, month.month + 1);
    final daysInMonth = next.difference(first).inDays;
    final startWeekday = first.weekday;
    final totalCells = ((startWeekday - 1) + daysInMonth + 6) ~/ 7 * 7;
    final isRtl = Directionality.of(context) == ui.TextDirection.rtl;

    return Column(
      children: [
        Row(
          textDirection: isRtl ? ui.TextDirection.rtl : ui.TextDirection.ltr,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (final d in const [1, 2, 3, 4, 5, 6, 7])
              Expanded(
                child: Center(
                  child: Text(
                    DateFormat.E(context.locale.toString())
                        .format(DateTime(2023, 1, d)),
                    style: AppTextStyles.forLocale(
                      context,
                      color: Theme.of(context).colorScheme.onSurface,
                      size: 11,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemCount: totalCells,
          itemBuilder: (context, i) {
            final dayNum = i - (startWeekday - 1) + 1;
            if (dayNum < 1 || dayNum > daysInMonth) {
              return const SizedBox.expand();
            }
            final date = DateTime(month.year, month.month, dayNum);
            final key = DateFormat('yyyy-MM-dd').format(date);
            final st = dayMap[key] ?? 'none';
            final isWeekend = date.weekday == DateTime.saturday ||
                date.weekday == DateTime.sunday;
            final bg = isWeekend && st == 'none'
                ? AppColors.outlineLight.withValues(alpha: 0.35)
                : colorFor(st);
            return Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: st == 'none' && !isWeekend
                    ? AppColors.outlineLight.withValues(alpha: 0.2)
                    : bg.withValues(alpha: st == 'none' ? 0.2 : 0.85),
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              child: Text(
                '$dayNum',
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 12,
                  weight: FontWeight.w600,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
