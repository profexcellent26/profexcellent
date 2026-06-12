import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/theme/admin_lms_theme.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/super_admin/data/models/platform_stats_model.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';

class SuperAdminDashboardScreen extends StatefulWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  State<SuperAdminDashboardScreen> createState() =>
      _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState
    extends State<SuperAdminDashboardScreen> {
  String _statsPeriod = 'daily';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<SuperAdminProvider>().loadDashboard(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SuperAdminProvider>();
    final stats = prov.stats;
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            SvgPicture.asset(
              'assets/image/svg/logo-line.svg',
              height: 24,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text('super_admin.dashboard'.tr()),
          ],
        ),
        automaticallyImplyLeading: false,
      ),
      body: prov.state == SuperAdminUiState.loading && stats == null
          ? const ProfSkeletonLoader()
          : RefreshIndicator(
              onRefresh: () =>
                  context.read<SuperAdminProvider>().loadDashboard(),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  _DashboardHeader(
                    onRefresh: () =>
                        context.read<SuperAdminProvider>().loadDashboard(),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (stats != null) ...[
                    _KpiGrid(stats: stats),
                    const SizedBox(height: AppSpacing.md),

                    _StatsSection(
                      period: _statsPeriod,
                      onPeriodChanged: (v) => setState(() => _statsPeriod = v),
                      stats: stats,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    _TopSellingCoursesSection(),
                    const SizedBox(height: AppSpacing.md),

                    _TopUsersSection(stats: stats),
                  ],
                  Text(
                    'Developed by Profexcellent',
                    textAlign: TextAlign.right,
                    style: AppTextStyles.forLocale(
                      context,
                      color: onSurface.withValues(alpha: 0.6),
                      size: 12,
                      weight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

// ── Widgets ────────────────────────────────────────────────────────────────────

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.onRefresh});
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back, Administrator',
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 24,
                  weight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('EEEE d MMMM yyyy', context.locale.toString())
                    .format(DateTime.now()),
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.outlineLight,
                  size: 13,
                  weight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh, size: 18),
          label: Text('super_admin.dashboard_ready.refresh_page'.tr()),
        ),
      ],
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.stats});
  final PlatformStatsModel stats;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _KpiData(
          label: 'Active courses',
          value: '${stats.totalSchools}',
          icon: Icons.menu_book_rounded,
          color: Theme.of(context).colorScheme.primary),
      _KpiData(
          label: 'Total Course Enrollments',
          value: '${stats.activeSchools}',
          icon: Icons.school_rounded,
          color: Colors.indigo),
      _KpiData(
          label: 'Total Students',
          value: '${stats.trialSchools}',
          icon: Icons.groups_rounded,
          color: Colors.pink),
      _KpiData(
          label: 'Total Instructors',
          value: '${stats.recentSignups.length}',
          icon: Icons.person_outline_rounded,
          color: Colors.teal),
      _KpiData(
          label: 'Total Transaction Amount',
          value: '${stats.mrr.toStringAsFixed(2)} MAD',
          icon: Icons.payments_outlined,
          color: Colors.green),
      _KpiData(
          label: 'Expiring subscriptions',
          value: '${stats.expiringSoonCount}',
          icon: Icons.reviews_outlined,
          color: Colors.orange),
    ];

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: cards.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisSpacing: AppSpacing.sm,
        childAspectRatio: 2.6,
      ),
      itemBuilder: (context, index) => _KpiCard(data: cards[index]),
    );
  }
}

class _KpiData {
  const _KpiData({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.data});
  final _KpiData data;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      child: ProfCard(
        variant: ProfCardVariant.elevated,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    data.value,
                    style: AppTextStyles.forLocale(
                      context,
                      color: Theme.of(context).colorScheme.primary,
                      size: 32,
                      weight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    data.label,
                    style: AppTextStyles.forLocale(
                      context,
                      color: AppColors.outlineLight,
                      size: 12,
                      weight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            CircleAvatar(
              radius: 18,
              backgroundColor: data.color.withValues(alpha: 0.14),
              child: Icon(data.icon, color: data.color, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsSection extends StatelessWidget {
  const _StatsSection({
    required this.period,
    required this.onPeriodChanged,
    required this.stats,
  });
  final String period;
  final ValueChanged<String> onPeriodChanged;
  final PlatformStatsModel stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _SectionHeader(title: 'Course & User Statistics'),
            ),
            Wrap(
              spacing: 8,
              children: [
                _PeriodChip(
                  label: 'Daily',
                  selected: period == 'daily',
                  onTap: () => onPeriodChanged('daily'),
                ),
                _PeriodChip(
                  label: 'Monthly',
                  selected: period == 'monthly',
                  onTap: () => onPeriodChanged('monthly'),
                ),
                _PeriodChip(
                  label: 'Yearly',
                  selected: period == 'yearly',
                  onTap: () => onPeriodChanged('yearly'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: _RevenueTrendChart(stats: stats),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _RevenueDonut(revenueByPlan: stats.revenueByPlan),
            ),
          ],
        ),
      ],
    );
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.outlineLight,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.outlineLight,
      ),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}

class _RevenueTrendChart extends StatelessWidget {
  const _RevenueTrendChart({required this.stats});
  final PlatformStatsModel stats;

  @override
  Widget build(BuildContext context) {
    final breakdown = stats.revenueByPlan;
    final spots = <FlSpot>[];
    for (int i = 0; i < 7; i++) {
      final fallback = (stats.mrr / 8) * (i + 1);
      final revenue = breakdown.isNotEmpty && i < breakdown.length
          ? double.tryParse('${breakdown[i]['revenue'] ?? fallback}') ?? fallback
          : fallback;
      spots.add(FlSpot(i.toDouble(), revenue));
    }

    return ProfCard(
      child: SizedBox(
        height: 300,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              horizontalInterval: (spots.last.y <= 0 ? 1 : spots.last.y / 4),
              getDrawingHorizontalLine: (_) => FlLine(
                color: Colors.grey.shade200,
                strokeWidth: 1,
              ),
              drawVerticalLine: false,
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, _) {
                    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                    final idx = value.toInt();
                    if (idx < 0 || idx >= labels.length) {
                      return const SizedBox.shrink();
                    }
                    return Text(
                      labels[idx],
                      style: const TextStyle(fontSize: 11),
                    );
                  },
                ),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: AppColors.primary,
                barWidth: 3,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                    radius: 2.5,
                    color: AppColors.primary,
                    strokeWidth: 0,
                  ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  color: AppColors.primary.withValues(alpha: 0.15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RevenueDonut extends StatelessWidget {
  const _RevenueDonut({required this.revenueByPlan});
  final List<Map<String, dynamic>> revenueByPlan;

  @override
  Widget build(BuildContext context) {
    final colors = [
      AppColors.primary,
      const Color(0xFF2E8B57),
      const Color(0xFF1E90FF),
      const Color(0xFFF3B11A),
    ];

    final sections = <PieChartSectionData>[];
    final values = revenueByPlan.isNotEmpty
        ? revenueByPlan
            .map((e) => double.tryParse('${e['revenue'] ?? 0}') ?? 0)
            .toList()
        : [statsFallbackValue(0), statsFallbackValue(1), statsFallbackValue(2), statsFallbackValue(3)];

    for (int i = 0; i < values.length; i++) {
      sections.add(PieChartSectionData(
        value: values[i],
        title: '',
        color: colors[i % colors.length],
        radius: 45,
        titleStyle: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ));
    }

    return ProfCard(
      child: SizedBox(
        height: 300,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${statsFallbackValue(4).toInt()} New User Overview',
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 18,
                weight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 38,
                  sectionsSpace: 2,
                ),
              ),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _legendDot('Students', colors[0]),
                _legendDot('Teacher', colors[1]),
                _legendDot('Courses', colors[2]),
                _legendDot('Enrollments', colors[3]),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  double statsFallbackValue(int idx) {
    const base = [8.0, 14.0, 3.0, 2.0, 27.0];
    return base[idx];
  }
}

class _TopSellingCoursesSection extends StatelessWidget {
  const _TopSellingCoursesSection();

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return ProfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _SectionHeader(
                    title:
                        'super_admin.dashboard_ready.top_selling'.tr()),
              ),
              TextButton(
                onPressed: () =>
                    context.go('/admin/lms/categories'),
                child:
                    Text('super_admin.dashboard_ready.view_all_courses'.tr()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStatePropertyAll(
                  AdminLmsColors.tableHeader.withValues(alpha: 0.98)),
              headingTextStyle: const TextStyle(
                color: AdminLmsColors.tableHeaderText,
                fontWeight: FontWeight.w700,
              ),
              columns: [
                DataColumn(
                    label: Text('super_admin.dashboard_ready.col_id'.tr())),
                DataColumn(
                    label:
                        Text('super_admin.dashboard_ready.col_course'.tr())),
                DataColumn(
                    label: Text(
                        'super_admin.dashboard_ready.col_category'.tr())),
                DataColumn(
                    label:
                        Text('super_admin.dashboard_ready.col_views'.tr())),
                DataColumn(
                    label:
                        Text('super_admin.dashboard_ready.col_price'.tr())),
                DataColumn(
                    label: Text(
                        'super_admin.dashboard_ready.col_instructor'.tr())),
                DataColumn(
                    label:
                        Text('super_admin.dashboard_ready.col_action'.tr())),
              ],
              rows: [
                _courseRow(context, primary, '#RMS-00012',
                    'Data Science & ML with Python', 'Data-Engineering', '13',
                    '13.00 MAD', 'Md Tanzin'),
                _courseRow(context, primary, '#RMS-00014', 'Typography',
                    'Creative', '12', '11.00 MAD', 'Nurul Huda'),
                _courseRow(context, primary, '#RMS-00009',
                    'Blockchain Development', 'Blockchain', '4', '17.00 MAD',
                    'Azlan Rahman'),
                _courseRow(context, primary, '#RMS-00007',
                    'Data Analytics Program', 'Data-Engineering', '2',
                    '19.00 MAD', 'Elina Noor'),
                _courseRow(context, primary, '#RMS-00003', 'Full Stack Web Dev',
                    'Web Development', '2', '29.00 MAD', 'Md Tanzin'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  DataRow _courseRow(
    BuildContext context,
    Color primary,
    String id,
    String course,
    String category,
    String views,
    String price,
    String instructor,
  ) {
    void demoSnack() {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'super_admin.dashboard_ready.demo_course_actions'.tr())),
      );
    }

    Widget iconAct(IconData icon, Color color, VoidCallback onPressed) {
      return IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 18, color: color),
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      );
    }

    return DataRow(cells: [
      DataCell(Text(id)),
      DataCell(SizedBox(width: 260, child: Text(course))),
      DataCell(Text(category)),
      DataCell(Text(views)),
      DataCell(Text(price)),
      DataCell(Text(instructor)),
      DataCell(Row(
        children: [
          iconAct(Icons.visibility_outlined, primary, demoSnack),
          iconAct(Icons.edit_outlined, Colors.orange, demoSnack),
          iconAct(Icons.delete_outline, Colors.red, demoSnack),
        ],
      )),
    ]);
  }
}

class _TopUsersSection extends StatelessWidget {
  const _TopUsersSection({required this.stats});
  final PlatformStatsModel stats;

  @override
  Widget build(BuildContext context) {
    final students = stats.recentSignups.take(5).toList();
    final instructors = stats.expiringSubscriptions.take(5).toList();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ProfCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeader(title: 'Top 5 Student'),
                const SizedBox(height: AppSpacing.sm),
                for (final s in students)
                  _SimpleUserRow(
                    name: '${s['name'] ?? 'User'}',
                    email: '${s['admin_email'] ?? ''}',
                    metricLabel: 'Buy Courses',
                    metricValue: '${s['plan_name'] ?? '-'}',
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: ProfCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeader(title: 'Top 5 Instructor'),
                const SizedBox(height: AppSpacing.sm),
                for (final i in instructors)
                  _SimpleUserRow(
                    name: '${i['school_name'] ?? 'Instructor'}',
                    email: '${i['plan_name'] ?? ''}',
                    metricLabel: 'Total Courses',
                    metricValue: '${i['days_remaining'] ?? 0}',
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SimpleUserRow extends StatelessWidget {
  const _SimpleUserRow({
    required this.name,
    required this.email,
    required this.metricLabel,
    required this.metricValue,
  });
  final String name;
  final String email;
  final String metricLabel;
  final String metricValue;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor:
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTextStyles.forLocale(
                    context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 15,
                    weight: FontWeight.w700,
                  ),
                ),
                Text(
                  email,
                  style: AppTextStyles.forLocale(
                    context,
                    color: AppColors.outlineLight,
                    size: 11,
                    weight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$metricLabel : $metricValue',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTextStyles.forLocale(
        context,
        color: Theme.of(context).colorScheme.onSurface,
        size: 15,
        weight: FontWeight.w700,
      ),
    );
  }
}
