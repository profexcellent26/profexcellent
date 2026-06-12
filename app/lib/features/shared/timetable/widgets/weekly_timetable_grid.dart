import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_slot_model.dart';

/// Mon–Fri grid, 07:00–18:00 (11 one-hour bands). RTL mirrors weekday columns.
class WeeklyTimetableGrid extends StatelessWidget {
  const WeeklyTimetableGrid({
    super.key,
    required this.slots,
    required this.weekOffset,
    required this.todayColumnIndex,
    required this.onSlotTap,
    this.studentParentView = true,
  });

  final List<TimetableSlotModel> slots;
  final int weekOffset;
  final int todayColumnIndex;
  final void Function(TimetableSlotModel slot) onSlotTap;
  final bool studentParentView;

  static const _startHour = 7;
  static const _endHour = 18;
  static const _hourH = 52.0;

  double get _totalH => (_endHour - _startHour) * _hourH;

  int _minutesFrom7(String hhmm) {
    final p = hhmm.split(':');
    final h = int.tryParse(p[0]) ?? 7;
    final m = p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0;
    return (h - _startHour) * 60 + m;
  }

  List<int> _dayOrder(BuildContext context) {
    const order = [1, 2, 3, 4, 5];
    final rtl = Directionality.of(context) == ui.TextDirection.rtl;
    return rtl ? order.reversed.toList() : order;
  }

  String _dayLabel(BuildContext context, int dow) {
    switch (dow) {
      case 1:
        return 'days.monday'.tr();
      case 2:
        return 'days.tuesday'.tr();
      case 3:
        return 'days.wednesday'.tr();
      case 4:
        return 'days.thursday'.tr();
      case 5:
        return 'days.friday'.tr();
      default:
        return '';
    }
  }

  Color _parseColor(String? hex) {
    if (hex == null || hex.length < 7) return AppColors.primary;
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppColors.primary;
    }
  }

  String _subtitle(TimetableSlotModel s) {
    if (studentParentView) {
      final t = s.teacherName ?? '';
      return t.isNotEmpty ? t : (s.roomName ?? '');
    }
    final parts = <String>[];
    if (s.className != null && s.className!.isNotEmpty) {
      parts.add(s.className!);
    }
    if (s.roomName != null && s.roomName!.isNotEmpty) {
      parts.add(s.roomName!);
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dayOrder = _dayOrder(context);
    const headerH = 36.0;

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 44,
                height: headerH,
                child: const SizedBox.shrink(),
              ),
              Expanded(
                child: Row(
                  children: [
                    for (final dow in dayOrder)
                      Expanded(
                        child: Center(
                          child: Text(
                            _dayLabel(context, dow),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.forLocale(
                              context,
                              color: dow == todayColumnIndex
                                  ? AppColors.primary
                                  : scheme.onSurface,
                              size: 12,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 44,
                child: SizedBox(
                  height: _totalH,
                  child: Column(
                    children: [
                      for (var h = _startHour; h < _endHour; h++)
                        SizedBox(
                          height: _hourH,
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Text(
                              '${h.toString().padLeft(2, '0')}:00',
                              style: AppTextStyles.forLocale(
                                context,
                                color: scheme.onSurface.withValues(alpha: 0.6),
                                size: 11,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SizedBox(
                  height: _totalH,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final dow in dayOrder)
                        Expanded(
                          child: _DayColumn(
                            dayOfWeek: dow,
                            highlight: dow == todayColumnIndex,
                            totalHeight: _totalH,
                            hourHeight: _hourH,
                            slots:
                                slots.where((s) => s.dayOfWeek == dow).toList(),
                            minutesFrom7: _minutesFrom7,
                            parseColor: _parseColor,
                            subtitleFor: _subtitle,
                            onTap: onSlotTap,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.dayOfWeek,
    required this.highlight,
    required this.totalHeight,
    required this.hourHeight,
    required this.slots,
    required this.minutesFrom7,
    required this.parseColor,
    required this.subtitleFor,
    required this.onTap,
  });

  final int dayOfWeek;
  final bool highlight;
  final double totalHeight;
  final double hourHeight;
  final List<TimetableSlotModel> slots;
  final int Function(String) minutesFrom7;
  final Color Function(String?) parseColor;
  final String Function(TimetableSlotModel) subtitleFor;
  final void Function(TimetableSlotModel) onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: totalHeight,
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: scheme.outline.withValues(alpha: 0.25)),
        ),
        color: highlight
            ? AppColors.primary.withValues(alpha: 0.06)
            : Colors.transparent,
      ),
      child: Stack(
        children: [
          for (var i = 0; i < 11; i++)
            Positioned(
              top: i * hourHeight,
              left: 0,
              right: 0,
              height: hourHeight,
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: scheme.outline.withValues(alpha: 0.15),
                    ),
                  ),
                ),
              ),
            ),
          ...slots.map((s) {
            final start = minutesFrom7(s.startTime);
            final end = minutesFrom7(s.endTime);
            final dur = (end - start).clamp(30, 24 * 60);
            final top = (start / 60) * hourHeight;
            final h = (dur / 60) * hourHeight;
            final bg = parseColor(s.colorHex);
            return Positioned(
              top: top,
              left: 2,
              right: 2,
              height: h.clamp(24, totalHeight),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.small),
                  onTap: () => onTap(s),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: bg.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(AppRadius.small),
                      border: s.hasSubstitution
                          ? Border.all(color: AppColors.warning, width: 2)
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.subjectName ?? 'timetable.no_class'.tr(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.forLocale(
                              context,
                              color: Colors.white,
                              size: 11,
                              weight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            subtitleFor(s),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.forLocale(
                              context,
                              color: Colors.white70,
                              size: 9,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
