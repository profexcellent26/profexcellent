import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

/// School admin — attendance analytics.
class AttendanceReportScreen extends StatefulWidget {
  const AttendanceReportScreen({super.key});

  @override
  State<AttendanceReportScreen> createState() => _AttendanceReportScreenState();
}

class _AttendanceReportScreenState extends State<AttendanceReportScreen> {
  ClassModel? _class;
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _month = DateTime(n.year, n.month);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final sp = context.read<StudentProvider>();
      if (sp.classes.isEmpty) await sp.loadClasses();
      await _refresh();
      if (mounted) setState(() {});
    });
  }

  Future<void> _refresh() async {
    final auth = context.read<AuthProvider>().user;
    final ap = context.read<AttendanceProvider>();
    await ap.loadReport(
      schoolId: auth?.schoolId,
      classId: _class?.id,
      month: _month.month,
      year: _month.year,
    );
    await ap.loadAtRiskStudents(auth?.schoolId);
  }

  @override
  Widget build(BuildContext context) {
    final ap = context.watch<AttendanceProvider>();
    final sp = context.watch<StudentProvider>();
    final scheme = Theme.of(context).colorScheme;
    final byClass = ap.report['by_class'];
    final overall =
        double.tryParse('${ap.report['overall_rate'] ?? 0}') ?? 0.0;
    final sessions = int.tryParse('${ap.report['sessions_held'] ?? 0}') ?? 0;
    final mostAbsent = ap.report['most_absent'];
    List<Map<String, dynamic>> absentList = [];
    if (mostAbsent is List) {
      absentList = mostAbsent.whereType<Map>().map((e) {
        return Map<String, dynamic>.from(e);
      }).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('attendance.report.title'.tr()),
        actions: [
          IconButton(
            onPressed: () async {
              final auth = context.read<AuthProvider>().user;
              try {
                await ap.exportReportPdf(
                  schoolId: auth?.schoolId,
                  classId: _class?.id,
                  month: _month.month,
                  year: _month.year,
                );
                if (context.mounted) {
                  ProfSnackbar.show(
                    context,
                    variant: ProfSnackbarVariant.success,
                    message: 'attendance.export_opened'.tr(),
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  ProfSnackbar.show(
                    context,
                    variant: ProfSnackbarVariant.error,
                    message: (ap.errorKey ?? 'app.error.generic').tr(),
                  );
                }
              }
            },
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          IconButton(
            onPressed: () async {
              final auth = context.read<AuthProvider>().user;
              try {
                await ap.exportReportExcel(
                  schoolId: auth?.schoolId,
                  classId: _class?.id,
                  month: _month.month,
                  year: _month.year,
                );
                if (context.mounted) {
                  ProfSnackbar.show(
                    context,
                    variant: ProfSnackbarVariant.success,
                    message: 'attendance.export_opened'.tr(),
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  ProfSnackbar.show(
                    context,
                    variant: ProfSnackbarVariant.error,
                    message: (ap.errorKey ?? 'app.error.generic').tr(),
                  );
                }
              }
            },
            icon: const Icon(Icons.table_chart_outlined),
          ),
        ],
      ),
      body: ap.state == AttendanceUiState.loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.table)
          : ap.state == AttendanceUiState.error && ap.report.isEmpty
              ? Center(child: Text((ap.errorKey ?? 'app.error.generic').tr()))
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                      DropdownButtonFormField<ClassModel?>(
                        value: _class,
                        decoration: InputDecoration(
                          labelText: 'exams.form.class'.tr(),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppRadius.medium),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<ClassModel?>(
                            value: null,
                            child: Text('app.all'),
                          ),
                          ...sp.classes.map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(c.displayName),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          setState(() => _class = v);
                          _refresh();
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ProfButton(
                        label: DateFormat.yMMMM(context.locale.toString())
                            .format(_month),
                        variant: ProfButtonVariant.secondary,
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _month,
                            firstDate: DateTime(_month.year - 2),
                            lastDate: DateTime(_month.year + 1),
                          );
                          if (picked != null) {
                            setState(() => _month = picked);
                            await _refresh();
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ProfCard(
                        variant: ProfCardVariant.elevated,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${overall.toStringAsFixed(0)}%',
                              style: AppTextStyles.forLocale(
                                context,
                                color: AppColors.primary,
                                size: 36,
                                weight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'attendance.statistics.rate'.tr(),
                              style: AppTextStyles.forLocale(
                                context,
                                color: scheme.onSurface.withValues(alpha: 0.7),
                                size: 14,
                                weight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '${'attendance.report.class_comparison'.tr()}: $sessions',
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
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'attendance.report.most_absent'.tr(),
                        style: AppTextStyles.forLocale(
                          context,
                          color: scheme.onSurface,
                          size: 16,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (absentList.isEmpty)
                        ProfEmptyState(
                          icon: Icons.person_off_outlined,
                          title: 'app.empty.title'.tr(),
                          subtitle: 'app.empty.subtitle'.tr(),
                        )
                      else
                        ...absentList.take(5).map((e) {
                          return ListTile(
                            leading: const Icon(Icons.person_outline),
                            title: Text('${e['name'] ?? ''}'),
                            subtitle: Text('${e['absences'] ?? 0}'),
                          );
                        }),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'attendance.report.class_comparison'.tr(),
                        style: AppTextStyles.forLocale(
                          context,
                          color: scheme.onSurface,
                          size: 16,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SizedBox(
                        height: 220,
                        child: byClass is List && byClass.isNotEmpty
                            ? BarChart(
                                BarChartData(
                                  titlesData: FlTitlesData(
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (v, m) {
                                          final i = v.toInt();
                                          if (i < 0 || i >= byClass.length) {
                                            return const SizedBox.shrink();
                                          }
                                          final row = byClass[i] as Map?;
                                          final name =
                                              row?['class_name']?.toString() ??
                                                  '';
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              top: AppSpacing.xs,
                                            ),
                                            child: Text(
                                              name.length > 6
                                                  ? '${name.substring(0, 6)}…'
                                                  : name,
                                              style: AppTextStyles.forLocale(
                                                context,
                                                color: scheme.onSurface,
                                                size: 10,
                                                weight: FontWeight.w500,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    leftTitles: const AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false),
                                    ),
                                    topTitles: const AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false),
                                    ),
                                    rightTitles: const AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false),
                                    ),
                                  ),
                                  borderData: FlBorderData(show: false),
                                  gridData: const FlGridData(show: false),
                                  barGroups: [
                                    for (var i = 0; i < byClass.length; i++)
                                      BarChartGroupData(
                                        x: i,
                                        barRods: [
                                          BarChartRodData(
                                            toY: double.tryParse(
                                                  '${(byClass[i] as Map)['rate'] ?? 0}',
                                                ) ??
                                                0,
                                            color: AppColors.primary,
                                            width: 18,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              )
                            : Center(
                                child: Text('app.empty.title'.tr()),
                              ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'attendance.at_risk.title'.tr(),
                        style: AppTextStyles.forLocale(
                          context,
                          color: scheme.onSurface,
                          size: 16,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (ap.atRisk.isEmpty)
                        Text(
                          'app.empty.subtitle'.tr(),
                          style: AppTextStyles.forLocale(
                            context,
                            color: scheme.onSurface.withValues(alpha: 0.65),
                            size: 13,
                            weight: FontWeight.w400,
                          ),
                        )
                      else
                        ...ap.atRisk.map((s) {
                          return ListTile(
                            leading: Icon(Icons.warning_amber_rounded,
                                color: AppColors.error),
                            title: Text(s.fullName),
                            subtitle: Text(s.className),
                            trailing: ProfCard(
                              variant: ProfCardVariant.bordered,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              child: Text(
                                '${s.ratePct.toStringAsFixed(0)}%',
                                style: AppTextStyles.forLocale(
                                  context,
                                  color: AppColors.error,
                                  size: 12,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}
