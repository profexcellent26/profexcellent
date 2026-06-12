import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>().user;
      if (auth != null) {
        await context.read<AttendanceProvider>().loadTeacherHistory(auth.id);
      }
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final ap = context.watch<AttendanceProvider>();
    return Scaffold(
      appBar: AppBar(title: Text('attendance.history.title'.tr())),
      body: ap.state == AttendanceUiState.loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
          : ap.teacherHistory.isEmpty
              ? ProfEmptyState(
                  icon: Icons.history,
                  title: 'app.empty.title'.tr(),
                  subtitle: 'app.empty.subtitle'.tr(),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: ap.teacherHistory.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, i) {
                    final s = ap.teacherHistory[i];
                    return ListTile(
                      tileColor: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.medium),
                      ),
                      title: Text(
                        s.className ?? s.classId,
                        style: AppTextStyles.forLocale(
                          context,
                          color: Theme.of(context).colorScheme.onSurface,
                          size: 15,
                          weight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(s.date),
                      trailing: Text(
                        DateFormat.yMMMd(context.locale.toString()).format(
                          DateTime.tryParse(s.date) ?? DateTime.now(),
                        ),
                        style: AppTextStyles.forLocale(
                          context,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.65),
                          size: 12,
                          weight: FontWeight.w400,
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
