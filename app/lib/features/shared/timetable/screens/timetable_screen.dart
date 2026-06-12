import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_slot_model.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';
import 'package:profexcellent/features/shared/timetable/widgets/weekly_timetable_grid.dart';

enum TimetableAudience { student, parent, teacher }

/// Shared timetable (student / parent / teacher).
class TimetableScreen extends StatefulWidget {
  const TimetableScreen({
    super.key,
    required this.audience,
    this.linkedStudentId,
  });

  final TimetableAudience audience;
  final String? linkedStudentId;

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  int _weekOffset = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>().user;
    final prov = context.read<TimetableProvider>();
    final year = DateTime.now().year.toString();
    switch (widget.audience) {
      case TimetableAudience.teacher:
        if (auth != null) {
          await prov.loadTimetable(teacherId: auth.id, academicYear: year);
        }
        break;
      case TimetableAudience.student:
        if (auth != null) {
          await prov.loadTimetable(studentId: auth.id, academicYear: year);
        }
        break;
      case TimetableAudience.parent:
        final sid = widget.linkedStudentId ??
            auth?.linkedStudentId ??
            auth?.id ??
            '';
        if (sid.isNotEmpty) {
          await prov.loadTimetable(studentId: sid, academicYear: year);
        }
        break;
    }
  }

  int _todayDow() {
    final d = DateTime.now();
    final w = d.weekday;
    return w <= 5 ? w : 1;
  }

  void _showSlotDetail(TimetableSlotModel s) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.subjectName ?? 'timetable.no_class'.tr(),
              style: AppTextStyles.forLocale(
                ctx,
                color: Theme.of(ctx).colorScheme.onSurface,
                size: 18,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${s.startTime} – ${s.endTime}',
              style: AppTextStyles.forLocale(
                ctx,
                color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.7),
                size: 14,
                weight: FontWeight.w500,
              ),
            ),
            if (s.teacherName != null)
              Text(
                s.teacherName!,
                style: AppTextStyles.forLocale(
                  ctx,
                  color: Theme.of(ctx).colorScheme.onSurface,
                  size: 14,
                  weight: FontWeight.w500,
                ),
              ),
            if (s.roomName != null)
              Text(
                s.roomName!,
                style: AppTextStyles.forLocale(
                  ctx,
                  color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.65),
                  size: 13,
                  weight: FontWeight.w400,
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TimetableProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('timetable.title'.tr()),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: 'timetable.week_view'.tr()),
            Tab(text: 'timetable.day_view'.tr()),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _weekOffset--),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    '${DateTime.now().year}',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.forLocale(
                      context,
                      color: Theme.of(context).colorScheme.onSurface,
                      size: 15,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _weekOffset++),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                if (prov.state == TimetableUiState.loading)
                  const ProfSkeletonLoader(variant: ProfSkeletonVariant.table)
                else if (prov.state == TimetableUiState.error)
                  Center(
                    child: Text((prov.errorKey ?? 'app.error.generic').tr()),
                  )
                else if (prov.slots.isEmpty)
                  ProfEmptyState(
                    icon: Icons.calendar_today_outlined,
                    title: 'timetable.no_class'.tr(),
                    subtitle: 'app.empty.subtitle'.tr(),
                  )
                else
                  WeeklyTimetableGrid(
                    slots: prov.slots,
                    weekOffset: _weekOffset,
                    todayColumnIndex: _todayDow(),
                    studentParentView:
                        widget.audience != TimetableAudience.teacher,
                    onSlotTap: _showSlotDetail,
                  ),
                _DayListView(
                  slots: prov.slots,
                  onTap: _showSlotDetail,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayListView extends StatelessWidget {
  const _DayListView({
    required this.slots,
    required this.onTap,
  });

  final List<TimetableSlotModel> slots;
  final void Function(TimetableSlotModel) onTap;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().weekday;
    final forToday =
        slots.where((s) => s.dayOfWeek == today || today > 5 && s.dayOfWeek == 1);
    final list = forToday.isNotEmpty
        ? forToday.toList()
        : slots.where((s) => s.dayOfWeek == 1).toList();
    if (list.isEmpty) {
      return ProfEmptyState(
        icon: Icons.event_busy,
        title: 'timetable.no_class'.tr(),
        subtitle: 'app.empty.subtitle'.tr(),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, i) {
        final s = list[i];
        return ListTile(
          tileColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
          title: Text(s.subjectName ?? ''),
          subtitle: Text('${s.startTime} – ${s.endTime}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => onTap(s),
        );
      },
    );
  }
}
