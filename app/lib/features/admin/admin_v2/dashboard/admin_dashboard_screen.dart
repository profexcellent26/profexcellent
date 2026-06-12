import 'package:easy_localization/easy_localization.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/statistiques_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/features/shared/subscriptions/widgets/subscription_banner_widget.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<StatistiquesV2Provider>().loadAdminDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<StatistiquesV2Provider>();
    final d = prov.data;
    final data = d ?? <String, dynamic>{};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.dashboard',
          breadcrumb: const [
            AdminBreadcrumbItem(labelKey: 'admin_ui.breadcrumb.dashboard'),
          ],
          onRefresh: () =>
              context.read<StatistiquesV2Provider>().loadAdminDashboard(),
        ),
        Expanded(
          child: prov.loading
              ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.card)
              : RefreshIndicator(
                  onRefresh: () => context
                      .read<StatistiquesV2Provider>()
                      .loadAdminDashboard(),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.lg,
                        ),
                        children: [
                          const SubscriptionBannerWidget(),
                          const SizedBox(height: AppSpacing.md),
                          _DashboardAlerts(data: data),
                          const SizedBox(height: AppSpacing.md),
                          _DashboardKpiSection(data: data, wide: wide),
                          const SizedBox(height: AppSpacing.md),
                          _SchoolStatisticsSection(data: data, wide: wide),
                          const SizedBox(height: AppSpacing.md),
                          _DashboardBottomTablesRow(
                            wide: wide,
                            formations: _castRows(data['top_formations']),
                            seances:
                                _castRows(data['seances_aujourd_hui_list']),
                          ),
                        ],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  static List<Map<String, dynamic>> _castRows(dynamic v) {
    if (v is! List) return [];
    return v.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}

class _DashboardKpiSection extends StatelessWidget {
  const _DashboardKpiSection({
    required this.data,
    required this.wide,
  });

  final Map<String, dynamic> data;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final cross = wide
        ? 3
        : (w >= 600)
            ? 2
            : 1;
    final pc = data['paiements_ce_mois'];
    double collecte = 0;
    if (pc is Map) {
      collecte = _dashToDouble(pc['collecte']);
    }

    final cards = <Widget>[
      _KpiStatCard(
        labelKey: 'admin_v2.dashboard.metric_paid_month_count',
        hintKey: 'admin_v2.dashboard.kpi_hint_paid_month',
        valueText: '${_dashToInt(data['paiements_payes_ce_mois'])}',
        icon: Icons.check_circle_rounded,
        iconBackground: const Color(0xFF22C55E),
      ),
      _KpiStatCard(
        labelKey: 'admin_v2.dashboard.metric_teachers_total',
        hintKey: 'admin_v2.dashboard.kpi_hint_teachers',
        valueText: '${_dashToInt(data['total_enseignants'])}',
        icon: Icons.school_rounded,
        iconBackground: const Color(0xFF38BDF8),
      ),
      _KpiStatCard(
        labelKey: 'admin_v2.dashboard.metric_students_total',
        hintKey: 'admin_v2.dashboard.kpi_hint_students',
        valueText: '${_dashToInt(data['total_etudiants_actifs'])}',
        icon: Icons.groups_2_rounded,
        iconBackground: const Color(0xFF1E3A5F),
      ),
      _KpiStatCard(
        labelKey: 'admin_v2.dashboard.metric_revenue_month',
        hintKey: 'admin_v2.dashboard.kpi_hint_revenue_month',
        valueText: _formatMoney(context, collecte),
        valueIsAccent: true,
        icon: Icons.account_balance_wallet_rounded,
        iconBackground: const Color(0xFF1E40AF),
      ),
      _KpiStatCard(
        labelKey: 'admin_v2.dashboard.metric_absences_month',
        hintKey: 'admin_v2.dashboard.kpi_hint_absences',
        valueText: '${_dashToInt(data['absences_ce_mois'])}',
        icon: Icons.person_off_rounded,
        iconBackground: const Color(0xFFF97316),
      ),
      _KpiStatCard(
        labelKey: 'admin_v2.dashboard.metric_unpaid_month',
        hintKey: 'admin_v2.dashboard.kpi_hint_unpaid',
        valueText: '${_dashToInt(data['paiements_non_payes_ce_mois'])}',
        icon: Icons.cancel_rounded,
        iconBackground: const Color(0xFFEA580C),
      ),
      _KpiStatCard(
        labelKey: 'admin_v2.dashboard.metric_training_revenue',
        hintKey: 'admin_v2.dashboard.kpi_hint_lms_revenue',
        valueText: _formatMoney(context, _dashToDouble(data['revenus_lms'])),
        valueIsAccent: true,
        icon: Icons.savings_rounded,
        iconBackground: const Color(0xFF16A34A),
      ),
      _KpiStatCard(
        labelKey: 'admin_v2.dashboard.metric_training_enrolled',
        hintKey: 'admin_v2.dashboard.kpi_hint_enrollments',
        valueText: '${_dashToInt(data['total_inscriptions_formations'])}',
        icon: Icons.how_to_reg_rounded,
        iconBackground: const Color(0xFF2563EB),
      ),
      _KpiStatCard(
        labelKey: 'admin_v2.dashboard.metric_active_trainings',
        hintKey: 'admin_v2.dashboard.kpi_hint_active_courses',
        valueText: '${_dashToInt(data['formations_actives'])}',
        icon: Icons.menu_book_rounded,
        iconBackground: const Color(0xFF0EA5E9),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = 12.0;
        final maxW = constraints.maxWidth;
        final cellW = (maxW - spacing * (cross - 1)) / cross;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards)
              SizedBox(
                width: cellW,
                child: card,
              ),
          ],
        );
      },
    );
  }

  static String _formatMoney(BuildContext context, double amount) {
    final locale = context.locale.toString();
    final fmt = NumberFormat.decimalPattern(locale);
    return '${fmt.format(amount)} MAD';
  }
}

class _KpiStatCard extends StatelessWidget {
  const _KpiStatCard({
    required this.labelKey,
    required this.hintKey,
    required this.valueText,
    required this.icon,
    required this.iconBackground,
    this.valueIsAccent = false,
  });

  final String labelKey;
  final String hintKey;
  final String valueText;
  final IconData icon;
  final Color iconBackground;
  final bool valueIsAccent;

  @override
  Widget build(BuildContext context) {
    final valueColor =
        valueIsAccent ? AdminUiColors.primary : AdminUiColors.textPrimary;
    return Container(
      decoration: BoxDecoration(
        color: AdminUiColors.bgCard,
        borderRadius: BorderRadius.circular(AdminUiRadius.lg),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.card,
      ),
      padding: const EdgeInsets.all(AdminUiSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(AdminUiRadius.sm),
            ),
            child: Icon(icon, color: const Color(0xFFFFFFFF), size: 26),
          ),
          const SizedBox(width: AdminUiSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  labelKey.tr(),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AdminUiColors.textSecondary,
                    height: 1.2,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  valueText,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: valueColor,
                    height: 1.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  hintKey.tr(),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AdminUiColors.textSecondary,
                    height: 1.2,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SchoolStatisticsSection extends StatelessWidget {
  const _SchoolStatisticsSection({
    required this.data,
    required this.wide,
  });

  final Map<String, dynamic> data;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AdminUiColors.primaryLight,
                borderRadius: BorderRadius.circular(AdminUiRadius.md),
              ),
              child: Icon(
                Icons.insights_rounded,
                color: AdminUiColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'admin_v2.dashboard.school_stats_title'.tr(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: AdminUiColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AdminUiSpacing.md),
        _RevenueLevelsRow(data: data, wide: wide),
      ],
    );
  }
}

class _DashboardAlerts extends StatelessWidget {
  const _DashboardAlerts({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final retards = data['etudiants_retard_paiement'];
    final nRetard = retards is List ? retards.length : 0;
    final nPres = _dashToInt(data['presences_non_marquees_aujourdhui']);
    if (nRetard == 0 && nPres == 0) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (nRetard > 0)
          _AlertBanner(
            borderColor: AdminUiColors.error,
            icon: Icons.payments_outlined,
            titleKey: 'admin_v2.dashboard.alert_payment_delay_title',
            subtitleKey: 'admin_v2.dashboard.alert_payment_delay_sub',
            count: nRetard,
          ),
        if (nRetard > 0 && nPres > 0) const SizedBox(height: AdminUiSpacing.sm),
        if (nPres > 0)
          _AlertBanner(
            borderColor: AdminUiColors.warning,
            icon: Icons.event_busy_outlined,
            titleKey: 'admin_v2.dashboard.alert_presence_unmarked_title',
            subtitleKey: 'admin_v2.dashboard.alert_presence_unmarked_sub',
            count: nPres,
          ),
      ],
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.borderColor,
    required this.icon,
    required this.titleKey,
    required this.subtitleKey,
    required this.count,
  });

  final Color borderColor;
  final IconData icon;
  final String titleKey;
  final String subtitleKey;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AdminUiSpacing.md),
      decoration: BoxDecoration(
        color: AdminUiColors.bgCard,
        borderRadius: BorderRadius.circular(AdminUiRadius.lg),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 48,
            decoration: BoxDecoration(
              color: borderColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: AdminUiSpacing.md),
          Icon(icon, color: borderColor, size: 22),
          const SizedBox(width: AdminUiSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleKey.tr(),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AdminUiColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitleKey.tr(namedArgs: {'count': '$count'}),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AdminUiColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RevenueLevelsRow extends StatelessWidget {
  const _RevenueLevelsRow({required this.data, required this.wide});

  final Map<String, dynamic> data;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final rev = data['revenus_12_mois'];
    final labels = <String>[];
    final values = <double>[];
    if (rev is List) {
      for (final e in rev) {
        if (e is Map) {
          final mo = _dashToInt(e['mois']);
          final yr = _dashToInt(e['annee']);
          values.add(_dashToDouble(e['revenu']));
          labels.add(_monthShort(context, mo, yr));
        }
      }
    }

    final rep = data['repartition_niveaux'];
    final levelEntries = <MapEntry<String, double>>[];
    if (rep is List) {
      for (final e in rep) {
        if (e is Map) {
          final n = '${e['niveau'] ?? '—'}';
          levelEntries.add(MapEntry(n, _dashToDouble(e['total'])));
        }
      }
    }

    final barCard = _RevenueBarCard(labels: labels, values: values);
    final pieCard = _LevelsPieCard(entries: levelEntries);

    return _WhiteCard(
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: barCard),
                const SizedBox(width: AdminUiSpacing.md),
                Expanded(flex: 2, child: pieCard),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                barCard,
                const SizedBox(height: AdminUiSpacing.md),
                pieCard,
              ],
            ),
    );
  }

  static String _monthShort(BuildContext context, int month, int year) {
    if (month < 1 || month > 12) return '$year';
    final d = DateTime(year, month);
    return DateFormat.MMM(context.locale.toString()).format(d);
  }
}

class _RevenueBarCard extends StatelessWidget {
  const _RevenueBarCard({required this.labels, required this.values});

  final List<String> labels;
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty || values.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'admin_v2.dashboard.chart_revenue_monthly'.tr(),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AdminUiColors.textPrimary,
            ),
          ),
          const SizedBox(height: AdminUiSpacing.md),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bar_chart_rounded,
                    size: 52,
                    color: AdminUiColors.primary.withValues(alpha: 0.35),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'admin_v2.dashboard.chart_empty'.tr(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AdminUiColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    final maxY = _maxBarY(values);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'admin_v2.dashboard.chart_revenue_monthly'.tr(),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AdminUiColors.textPrimary,
          ),
        ),
        const SizedBox(height: AdminUiSpacing.md),
        SizedBox(
          height: 220,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY <= 5 ? 1 : (maxY / 4).ceilToDouble(),
                getDrawingHorizontalLine: (_) => FlLine(
                  color: AdminUiColors.border.withValues(alpha: 0.6),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (v, m) {
                      final i = v.toInt();
                      if (i < 0 || i >= labels.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          labels[i],
                          style: const TextStyle(
                            fontSize: 10,
                            color: AdminUiColors.textSecondary,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    getTitlesWidget: (v, m) => Text(
                      v == v.roundToDouble()
                          ? '${v.toInt()}'
                          : v.toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AdminUiColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < values.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: values[i],
                        color: AdminUiColors.primary,
                        width: 14,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AdminUiRadius.sm),
                        ),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxY,
                          color: AdminUiColors.primaryLight,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static double _maxBarY(List<double> values) {
    if (values.isEmpty) return 5;
    final m = values.reduce((a, b) => a > b ? a : b);
    return m <= 0 ? 5 : m * 1.2;
  }
}

class _LevelsPieCard extends StatelessWidget {
  const _LevelsPieCard({required this.entries});

  final List<MapEntry<String, double>> entries;

  static const _palette = <Color>[
    Color(0xFF4F46E5),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF7C3AED),
    Color(0xFF3B82F6),
    Color(0xFFEC4899),
  ];

  @override
  Widget build(BuildContext context) {
    final sum = entries.fold<double>(0, (a, e) => a + e.value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'admin_v2.dashboard.chart_levels'.tr(),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AdminUiColors.textPrimary,
          ),
        ),
        const SizedBox(height: AdminUiSpacing.md),
        if (entries.isEmpty || sum <= 0)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.pie_chart_outline_rounded,
                    size: 52,
                    color: AdminUiColors.secondary.withValues(alpha: 0.4),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'admin_v2.dashboard.chart_empty'.tr(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AdminUiColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 160,
                height: 160,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 48,
                    sections: [
                      for (var i = 0; i < entries.length; i++)
                        PieChartSectionData(
                          color: _palette[i % _palette.length],
                          value: entries[i].value,
                          radius: 52,
                          title: '',
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AdminUiSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < entries.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: _palette[i % _palette.length],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${entries[i].key} — ${entries[i].value.toInt()}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF4B5563),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _DashboardBottomTablesRow extends StatelessWidget {
  const _DashboardBottomTablesRow({
    required this.wide,
    required this.formations,
    required this.seances,
  });

  final bool wide;
  final List<Map<String, dynamic>> formations;
  final List<Map<String, dynamic>> seances;

  @override
  Widget build(BuildContext context) {
    final a = _RecentCoursesTable(rows: formations);
    final b = _TodaySeancesTable(rows: seances);
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: a),
          const SizedBox(width: AdminUiSpacing.md),
          Expanded(child: b),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        a,
        const SizedBox(height: AdminUiSpacing.md),
        b,
      ],
    );
  }
}

double _dashToDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? 0;
}

int _dashToInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? 0;
}

class _WhiteCard extends StatelessWidget {
  const _WhiteCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AdminUiSpacing.md),
      decoration: BoxDecoration(
        color: AdminUiColors.bgCard,
        borderRadius: BorderRadius.circular(AdminUiRadius.lg),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.card,
      ),
      child: child,
    );
  }
}

class _RecentCoursesTable extends StatelessWidget {
  const _RecentCoursesTable({required this.rows});

  final List<Map<String, dynamic>> rows;

  @override
  Widget build(BuildContext context) {
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'admin_v2.dashboard.recent_courses_title'.tr(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AdminUiColors.textPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/admin/formations'),
                child: Text('admin_v2.dashboard.view_all_courses'.tr()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor:
                  WidgetStateProperty.all(AdminUiColors.tableHeader),
              dataRowMinHeight: 48,
              headingTextStyle: const TextStyle(
                color: AdminUiColors.tableHeaderText,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              columns: [
                DataColumn(label: Text('admin_v2.dashboard.col_id'.tr())),
                DataColumn(label: Text('admin_v2.dashboard.col_course'.tr())),
                DataColumn(label: Text('admin_v2.dashboard.col_category'.tr())),
                DataColumn(label: Text('admin_v2.dashboard.col_views'.tr())),
                DataColumn(label: Text('admin_v2.dashboard.col_price'.tr())),
                DataColumn(
                  label: Text('admin_v2.dashboard.col_instructor'.tr()),
                ),
                DataColumn(label: Text('admin_ui.table.col_action'.tr())),
              ],
              rows: [
                for (final r in rows)
                  DataRow(
                    cells: [
                      DataCell(Text(
                        '#PE-${(r['id'] ?? 0).toString().padLeft(6, '0')}',
                      )),
                      DataCell(Text(
                        '${r['titre'] ?? '—'}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      )),
                      DataCell(Text('${r['categorie_nom'] ?? '—'}')),
                      DataCell(Text('${r['vues'] ?? 0}')),
                      DataCell(Text(
                        '${_dashToDouble(r['prix']).toStringAsFixed(2)} MAD',
                      )),
                      DataCell(Text('${r['enseignant_nom'] ?? '—'}')),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'admin_ui.actions.view'.tr(),
                              icon: Icon(
                                Icons.visibility_outlined,
                                color: AdminUiColors.primary,
                                size: 20,
                              ),
                              onPressed: () {
                                final id = r['id'];
                                if (id != null) {
                                  context.push('/admin/formations/$id');
                                }
                              },
                            ),
                            IconButton(
                              tooltip: 'admin_ui.actions.edit'.tr(),
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: Color(0xFFF59E0B),
                                size: 20,
                              ),
                              onPressed: () {
                                final id = r['id'];
                                if (id != null) {
                                  context.push('/admin/formations/$id');
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.menu_book_outlined,
                      size: 48,
                      color: AdminUiColors.primary.withValues(alpha: 0.35),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'admin_v2.dashboard.table_empty'.tr(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TodaySeancesTable extends StatelessWidget {
  const _TodaySeancesTable({required this.rows});

  final List<Map<String, dynamic>> rows;

  @override
  Widget build(BuildContext context) {
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'admin_v2.dashboard.sessions_today_title'.tr(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AdminUiColors.textPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/admin/seances'),
                child: Text('admin_v2.dashboard.view_all_sessions'.tr()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor:
                  WidgetStateProperty.all(AdminUiColors.tableHeader),
              dataRowMinHeight: 48,
              headingTextStyle: const TextStyle(
                color: AdminUiColors.tableHeaderText,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              columns: [
                DataColumn(label: Text('admin_v2.dashboard.col_groupe'.tr())),
                DataColumn(label: Text('admin_v2.dashboard.col_matiere'.tr())),
                DataColumn(label: Text('admin_v2.dashboard.col_heure'.tr())),
                DataColumn(
                  label: Text('admin_v2.dashboard.col_instructor'.tr()),
                ),
                DataColumn(label: Text('admin_v2.dashboard.col_status'.tr())),
              ],
              rows: [
                for (final r in rows)
                  DataRow(
                    cells: [
                      DataCell(Text('${r['groupe_nom'] ?? '—'}')),
                      DataCell(Text('${r['matiere_nom'] ?? '—'}')),
                      DataCell(Text(_timeRange(r))),
                      DataCell(Text('${r['enseignant_nom'] ?? '—'}')),
                      DataCell(Text(_statusLabel(r['statut']))),
                    ],
                  ),
              ],
            ),
          ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.event_available_outlined,
                      size: 48,
                      color: AdminUiColors.secondary.withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'admin_v2.dashboard.sessions_table_empty'.tr(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _timeRange(Map<String, dynamic> r) {
    final a = '${r['heure_debut'] ?? ''}';
    final b = '${r['heure_fin'] ?? ''}';
    if (a.isEmpty && b.isEmpty) return '—';
    return '$a – $b';
  }

  String _statusLabel(dynamic raw) {
    final s = '$raw';
    switch (s) {
      case 'programmee':
        return 'admin_v2.dashboard.seance_status_programmee'.tr();
      case 'effectuee':
        return 'admin_v2.dashboard.seance_status_effectuee'.tr();
      case 'annulee':
        return 'admin_v2.dashboard.seance_status_annulee'.tr();
      default:
        return '—';
    }
  }
}
