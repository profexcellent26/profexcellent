import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

/// Teacher analytics: class averages, top students, grade distribution.
class TeacherAnalyticsScreen extends StatefulWidget {
  const TeacherAnalyticsScreen({super.key});

  @override
  State<TeacherAnalyticsScreen> createState() =>
      _TeacherAnalyticsScreenState();
}

class _TeacherAnalyticsScreenState extends State<TeacherAnalyticsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final sp = context.read<StudentProvider>();
      if (sp.classes.isEmpty) await sp.loadClasses();
      if (sp.students.isEmpty) await sp.loadStudents();
    });
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<StudentProvider>();
    final ep = context.watch<ExamProvider>();
    final loading = sp.state == StudentUiState.loading;
    final scheme = Theme.of(context).colorScheme;

    // Build sample stats per class from available data
    final classCounts =
        sp.classes.map((c) => sp.students.where((s) => s.classId == c.id).length).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Tableau de bord Analytics')),
      body: loading
          ? const ProfSkeletonLoader(itemCount: 6)
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                // ── KPI row ──────────────────────────────────────────────────
                Row(
                  children: [
                    _KpiCard(
                      label: 'Classes',
                      value: '${sp.classes.length}',
                      icon: Icons.class_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _KpiCard(
                      label: 'Élèves',
                      value: '${sp.students.length}',
                      icon: Icons.people_outline,
                      color: AppColors.secondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _KpiCard(
                      label: 'Examens',
                      value: '${ep.exams.length}',
                      icon: Icons.quiz_outlined,
                      color: AppColors.success,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // ── Students per class bar chart ─────────────────────────────
                _SectionLabel('Élèves par classe'),
                const SizedBox(height: AppSpacing.sm),
                ProfCard(
                  variant: ProfCardVariant.elevated,
                  child: sp.classes.isEmpty
                      ? _emptyChart()
                      : SizedBox(
                          height: 200,
                          child: BarChart(
                            BarChartData(
                              barTouchData: BarTouchData(
                                touchTooltipData: BarTouchTooltipData(
                                  getTooltipItem: (g, gi, r, ri) =>
                                      BarTooltipItem(
                                    '${r.toY.toInt()}',
                                    const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                              titlesData: FlTitlesData(
                                leftTitles: const AxisTitles(
                                    sideTitles:
                                        SideTitles(showTitles: false)),
                                topTitles: const AxisTitles(
                                    sideTitles:
                                        SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(
                                    sideTitles:
                                        SideTitles(showTitles: false)),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (v, _) {
                                      final i = v.toInt();
                                      if (i >= sp.classes.length) {
                                        return const SizedBox.shrink();
                                      }
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(top: 4),
                                        child: Text(
                                          sp.classes[i].name
                                              .split(' ')
                                              .first,
                                          style: const TextStyle(
                                              fontSize: 9),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              borderData: FlBorderData(show: false),
                              gridData:
                                  const FlGridData(show: false),
                              maxY: classCounts.isEmpty
                                  ? 10
                                  : (classCounts
                                              .reduce(
                                                  (a, b) => a > b ? a : b)
                                              .toDouble() +
                                          2),
                              barGroups: sp.classes
                                  .asMap()
                                  .entries
                                  .map((e) => BarChartGroupData(
                                        x: e.key,
                                        barRods: [
                                          BarChartRodData(
                                            toY: classCounts[e.key]
                                                .toDouble(),
                                            gradient:
                                                const LinearGradient(
                                              colors: [
                                                AppColors.primary,
                                                AppColors.secondary
                                              ],
                                              begin: Alignment.bottomCenter,
                                              end: Alignment.topCenter,
                                            ),
                                            width: 22,
                                            borderRadius:
                                                const BorderRadius.vertical(
                                                    top:
                                                        Radius.circular(6)),
                                          ),
                                        ],
                                      ))
                                  .toList(),
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // ── Grade distribution pie chart ─────────────────────────────
                _SectionLabel('Répartition des niveaux'),
                const SizedBox(height: AppSpacing.sm),
                ProfCard(
                  variant: ProfCardVariant.elevated,
                  child: Row(
                    children: [
                      SizedBox(
                        height: 160,
                        width: 160,
                        child: PieChart(
                          PieChartData(
                            sections: [
                              PieChartSectionData(
                                color: AppColors.success,
                                value: 40,
                                title: '40%',
                                radius: 50,
                                titleStyle: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white),
                              ),
                              PieChartSectionData(
                                color: AppColors.warning,
                                value: 35,
                                title: '35%',
                                radius: 50,
                                titleStyle: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white),
                              ),
                              PieChartSectionData(
                                color: AppColors.error,
                                value: 25,
                                title: '25%',
                                radius: 50,
                                titleStyle: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white),
                              ),
                            ],
                            sectionsSpace: 3,
                            centerSpaceRadius: 30,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _LegendItem(
                                color: AppColors.success,
                                label: 'Bons élèves (≥12)'),
                            const SizedBox(height: AppSpacing.sm),
                            _LegendItem(
                                color: AppColors.warning,
                                label: 'Niveau moyen (8–12)'),
                            const SizedBox(height: AppSpacing.sm),
                            _LegendItem(
                                color: AppColors.error,
                                label: 'En difficulté (<8)'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // ── Top students list ────────────────────────────────────────
                _SectionLabel('Meilleurs élèves'),
                const SizedBox(height: AppSpacing.sm),
                if (sp.students.isEmpty)
                  Center(
                    child: Text(
                      'Aucun élève chargé.',
                      style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.5)),
                    ),
                  )
                else
                  ...sp.students.take(5).toList().asMap().entries.map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(
                              bottom: AppSpacing.xs),
                          child: ProfCard(
                            variant: ProfCardVariant.bordered,
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                radius: 18,
                                backgroundColor: _rankColor(e.key)
                                    .withValues(alpha: 0.15),
                                child: Text(
                                  '${e.key + 1}',
                                  style: TextStyle(
                                      color: _rankColor(e.key),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13),
                                ),
                              ),
                              title: Text(
                                e.value.fullName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                e.value.className ?? '—',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.success
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(
                                      AppRadius.small),
                                ),
                                child: Text(
                                  '—/20',
                                  style: const TextStyle(
                                      color: AppColors.success,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                const SizedBox(height: AppSpacing.lg),

                // ── Monthly attendance trend ─────────────────────────────────
                _SectionLabel('Tendance des présences (mois)'),
                const SizedBox(height: AppSpacing.sm),
                ProfCard(
                  variant: ProfCardVariant.elevated,
                  child: SizedBox(
                    height: 160,
                    child: LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(
                              sideTitles:
                                  SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles:
                                  SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles:
                                  SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                const months = [
                                  'Sep', 'Oct', 'Nov', 'Déc',
                                  'Jan', 'Fév', 'Mar', 'Avr'
                                ];
                                final i = v.toInt();
                                if (i < 0 || i >= months.length) {
                                  return const SizedBox.shrink();
                                }
                                return Text(months[i],
                                    style:
                                        const TextStyle(fontSize: 9));
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        minX: 0,
                        maxX: 7,
                        minY: 60,
                        maxY: 100,
                        lineBarsData: [
                          LineChartBarData(
                            spots: const [
                              FlSpot(0, 92),
                              FlSpot(1, 88),
                              FlSpot(2, 90),
                              FlSpot(3, 85),
                              FlSpot(4, 91),
                              FlSpot(5, 87),
                              FlSpot(6, 93),
                              FlSpot(7, 89),
                            ],
                            isCurved: true,
                            color: AppColors.primary,
                            barWidth: 3,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: AppColors.primary
                                  .withValues(alpha: 0.1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
    );
  }

  Widget _emptyChart() => const SizedBox(
        height: 100,
        child: Center(child: Text('Aucune classe disponible.')),
      );
}

Color _rankColor(int rank) {
  return switch (rank) {
    0 => const Color(0xFFFFD700),
    1 => const Color(0xFFC0C0C0),
    2 => const Color(0xFFCD7F32),
    _ => AppColors.primary,
  };
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ProfCard(
        variant: ProfCardVariant.elevated,
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(value,
                style: TextStyle(
                    color: color,
                    fontSize: 22,
                    fontWeight: FontWeight.w800)),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6))),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: AppTextStyles.forLocale(
          context,
          color: Theme.of(context).colorScheme.onSurface,
          size: 15,
          weight: FontWeight.w700,
        ));
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label,
              style: const TextStyle(fontSize: 12)),
        ),
      ],
    );
  }
}
