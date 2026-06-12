import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

class ProfDashboardScreen extends StatefulWidget {
  const ProfDashboardScreen({super.key});

  @override
  State<ProfDashboardScreen> createState() => _ProfDashboardScreenState();
}

class _ProfDashboardScreenState extends State<ProfDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<ProfV2Provider>();
      p.loadDashboard();
      p.loadEtudiants();
      p.loadSeances();
      p.loadGroupes();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfV2Provider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfPageHeader(
          title: 'Tableau de bord',
          subtitle: 'Vue d\'ensemble de votre activité',
          onRefresh: () {
            p.loadDashboard();
            p.loadEtudiants();
            p.loadSeances();
          },
        ),
        Expanded(
          child: p.loading && p.dashboard == null
              ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.card)
              : RefreshIndicator(
                  onRefresh: () async {
                    await p.loadDashboard();
                    await p.loadEtudiants();
                    await p.loadSeances();
                  },
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      final data = p.dashboard ?? {};
                      return ListView(
                        padding: const EdgeInsets.only(bottom: 32),
                        children: [
                          _KpiGrid(data: data, p: p, wide: wide),
                          const SizedBox(height: ProfUiSpacing.md),
                          _QuickActionsRow(wide: wide),
                          const SizedBox(height: ProfUiSpacing.md),
                          _ChartsSection(data: data, wide: wide),
                          const SizedBox(height: ProfUiSpacing.md),
                          _UpcomingSeancesCard(seances: p.seances),
                        ],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

// ─── KPI Grid ────────────────────────────────────────────────────────

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.data, required this.p, required this.wide});
  final Map<String, dynamic> data;
  final ProfV2Provider p;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final fmt = NumberFormat.decimalPattern(locale);
    final revMensuel =
        _toDouble(data['revenu_mensuel'] ?? data['revenu_ce_mois'] ?? 0);
    final revAnnuel =
        _toDouble(data['revenu_annuel'] ?? data['revenu_annee'] ?? 0);

    final cards = <Widget>[
      ProfStatCard(
        label: 'Mes étudiants',
        value: '${_toInt(data['mes_etudiants_count'] ?? p.etudiants.length)}',
        icon: Icons.school_outlined,
        iconColor: const Color(0xFF1E3A8A),
        hint: 'Étudiants actifs',
        onTap: () => context.go('/prof/etudiants'),
      ),
      ProfStatCard(
        label: 'Groupes',
        value: '${_toInt(data['groupes_count'] ?? p.groupes.length)}',
        icon: Icons.groups_outlined,
        iconColor: const Color(0xFF0F766E),
        hint: 'Groupes actifs',
        onTap: () => context.go('/prof/groupes'),
      ),
      ProfStatCard(
        label: 'Séances ce mois',
        value: '${_toInt(data['seances_ce_mois'] ?? p.seances.length)}',
        icon: Icons.calendar_today_outlined,
        iconColor: const Color(0xFF4F46E5),
        hint: 'Sessions planifiées',
        onTap: () => context.go('/prof/seances'),
      ),
      ProfStatCard(
        label: 'Revenus ce mois',
        value: '${fmt.format(revMensuel)} MAD',
        icon: Icons.account_balance_wallet_outlined,
        iconColor: const Color(0xFF16A34A),
        valueColor: ProfUiColors.primary,
        hint: 'Revenus mensuels',
        onTap: () => context.go('/prof/finance'),
      ),
      ProfStatCard(
        label: 'Revenus annuels',
        value: '${fmt.format(revAnnuel)} MAD',
        icon: Icons.savings_outlined,
        iconColor: const Color(0xFF1D4ED8),
        valueColor: ProfUiColors.primary,
        hint: 'Revenus de l\'année',
        onTap: () => context.go('/prof/finance'),
      ),
      ProfStatCard(
        label: 'Présences non marquées',
        value:
            '${_toInt(data['presences_non_marquees'] ?? 0)}',
        icon: Icons.fact_check_outlined,
        iconColor: const Color(0xFFF97316),
        hint: 'À marquer aujourd\'hui',
        onTap: () => context.go('/prof/presences'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = wide ? 3 : (constraints.maxWidth >= 600 ? 2 : 1);
        final spacing = 12.0;
        final cellW = (constraints.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards)
              SizedBox(width: cellW, child: card),
          ],
        );
      },
    );
  }
}

// ─── Quick actions ───────────────────────────────────────────────────

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({required this.wide});
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickAction(
        icon: Icons.person_add_outlined,
        label: 'Ajouter\nétudiant',
        color: const Color(0xFF1E3A8A),
        onTap: () => context.go('/prof/etudiants/new'),
      ),
      _QuickAction(
        icon: Icons.add_circle_outline,
        label: 'Planifier\nséance',
        color: const Color(0xFF4F46E5),
        onTap: () => context.go('/prof/seances/new'),
      ),
      _QuickAction(
        icon: Icons.videocam_outlined,
        label: 'Cours\nen ligne',
        color: const Color(0xFF0F766E),
        onTap: () => context.go('/prof/live'),
      ),
      _QuickAction(
        icon: Icons.edit_note_outlined,
        label: 'Créer\nexamen',
        color: const Color(0xFF7C3AED),
        onTap: () => context.go('/prof/exams/new'),
      ),
      _QuickAction(
        icon: Icons.bar_chart_outlined,
        label: 'Voir\nrapports',
        color: const Color(0xFFF97316),
        onTap: () => context.go('/prof/rapports'),
      ),
    ];

    return ProfWhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfSectionHeader(
            title: 'Actions rapides',
            icon: Icons.flash_on_rounded,
          ),
          const SizedBox(height: ProfUiSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: actions,
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(ProfUiRadius.lg),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ProfUiColors.textSecondary,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Charts ──────────────────────────────────────────────────────────

class _ChartsSection extends StatelessWidget {
  const _ChartsSection({required this.data, required this.wide});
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
          final mo = _toInt(e['mois']);
          final yr = _toInt(e['annee']);
          values.add(_toDouble(e['revenu']));
          labels.add(_monthShort(context, mo, yr));
        }
      }
    }

    final groupsData = data['etudiants_par_groupe'];
    final groupLabels = <String>[];
    final groupValues = <double>[];
    if (groupsData is List) {
      for (final e in groupsData) {
        if (e is Map) {
          groupLabels.add('${e['groupe_nom'] ?? '—'}');
          groupValues.add(_toDouble(e['total']));
        }
      }
    }

    final barChart = _RevenueBarChart(labels: labels, values: values);
    final pieChart = _GroupPieChart(labels: groupLabels, values: groupValues);

    return ProfWhiteCard(
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: barChart),
                const SizedBox(width: ProfUiSpacing.md),
                Expanded(flex: 2, child: pieChart),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                barChart,
                const SizedBox(height: ProfUiSpacing.md),
                pieChart,
              ],
            ),
    );
  }

  static String _monthShort(BuildContext context, int month, int year) {
    if (month < 1 || month > 12) return '$year';
    final d = DateTime(year, month);
    final locale = Localizations.localeOf(context).toString();
    return DateFormat.MMM(locale).format(d);
  }
}

class _RevenueBarChart extends StatelessWidget {
  const _RevenueBarChart({required this.labels, required this.values});
  final List<String> labels;
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    if (values.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Revenus mensuels',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: ProfUiColors.textPrimary,
            ),
          ),
          const SizedBox(height: ProfUiSpacing.md),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bar_chart_rounded,
                      size: 52,
                      color: ProfUiColors.primary.withValues(alpha: 0.3)),
                  const SizedBox(height: 12),
                  Text('Aucune donnée disponible',
                      style: TextStyle(color: c.textSecondary, fontSize: 14)),
                ],
              ),
            ),
          ),
        ],
      );
    }
    final maxY = _maxY(values);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Revenus mensuels',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: ProfUiColors.textPrimary,
          ),
        ),
        const SizedBox(height: ProfUiSpacing.md),
        SizedBox(
          height: 220,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval:
                    maxY <= 5 ? 1 : (maxY / 4).ceilToDouble(),
                getDrawingHorizontalLine: (_) => FlLine(
                  color: ProfUiColors.border.withValues(alpha: 0.6),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (v, _) {
                      final i = v.toInt();
                      if (i < 0 || i >= labels.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(labels[i],
                            style: const TextStyle(
                                fontSize: 10,
                                color: ProfUiColors.textSecondary)),
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    getTitlesWidget: (v, _) => Text(
                      v == v.roundToDouble()
                          ? '${v.toInt()}'
                          : v.toStringAsFixed(0),
                      style: const TextStyle(
                          fontSize: 10, color: ProfUiColors.textSecondary),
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
                        color: ProfUiColors.primary,
                        width: 14,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(ProfUiRadius.sm)),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxY,
                          color: ProfUiColors.primaryLight,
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

  static double _maxY(List<double> v) {
    if (v.isEmpty) return 5;
    final m = v.reduce((a, b) => a > b ? a : b);
    return m <= 0 ? 5 : m * 1.2;
  }
}

class _GroupPieChart extends StatelessWidget {
  const _GroupPieChart({required this.labels, required this.values});
  final List<String> labels;
  final List<double> values;

  static const _palette = <Color>[
    Color(0xFF4F46E5),
    Color(0xFF0F766E),
    Color(0xFFF59E0B),
    Color(0xFF7C3AED),
    Color(0xFF3B82F6),
    Color(0xFFEC4899),
  ];

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    final sum = values.fold<double>(0, (a, b) => a + b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Étudiants par groupe',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: ProfUiColors.textPrimary,
          ),
        ),
        const SizedBox(height: ProfUiSpacing.md),
        if (labels.isEmpty || sum <= 0)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.pie_chart_outline_rounded,
                      size: 52,
                      color: ProfUiColors.secondary.withValues(alpha: 0.4)),
                  const SizedBox(height: 12),
                  Text('Aucun groupe créé',
                      style: TextStyle(color: c.textSecondary, fontSize: 14)),
                ],
              ),
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 150,
                height: 150,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 44,
                    sections: [
                      for (var i = 0; i < values.length; i++)
                        PieChartSectionData(
                          color: _palette[i % _palette.length],
                          value: values[i],
                          radius: 48,
                          title: '',
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: ProfUiSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < labels.length; i++)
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
                                '${labels[i]} — ${values[i].toInt()}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: ProfUiColors.textSecondary,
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

// ─── Upcoming séances ─────────────────────────────────────────────────

class _UpcomingSeancesCard extends StatelessWidget {
  const _UpcomingSeancesCard({required this.seances});
  final List<Map<String, dynamic>> seances;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    final upcoming = seances.take(5).toList();
    return ProfWhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: ProfSectionHeader(
                  title: 'Prochaines séances',
                  icon: Icons.event_outlined,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/prof/seances'),
                child: const Text('Voir tout'),
              ),
            ],
          ),
          const SizedBox(height: ProfUiSpacing.sm),
          if (upcoming.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.event_available_outlined,
                      size: 48,
                      color: ProfUiColors.primary.withValues(alpha: 0.3)),
                  const SizedBox(height: 12),
                  Text('Aucune séance planifiée',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(color: c.textSecondary, fontSize: 14)),
                ],
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(ProfUiColors.primary),
                headingTextStyle: const TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                dataRowMinHeight: 48,
                columns: const [
                  DataColumn(label: Text('Matière')),
                  DataColumn(label: Text('Groupe')),
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('Heure')),
                  DataColumn(label: Text('Statut')),
                ],
                rows: [
                  for (final s in upcoming)
                    DataRow(cells: [
                      DataCell(Text('${s['matiere_nom'] ?? '—'}',
                          style: const TextStyle(fontWeight: FontWeight.w600))),
                      DataCell(Text('${s['groupe_nom'] ?? '—'}')),
                      DataCell(Text('${s['date'] ?? '—'}')),
                      DataCell(Text(
                          '${s['heure_debut'] ?? '—'} – ${s['heure_fin'] ?? '—'}')),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _statusColor(s['statut']).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Text(
                            _statusLabel(s['statut']),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _statusColor(s['statut']),
                            ),
                          ),
                        ),
                      ),
                    ]),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _statusLabel(dynamic v) {
    switch ('$v') {
      case 'programmee':
        return 'Programmée';
      case 'effectuee':
        return 'Effectuée';
      case 'annulee':
        return 'Annulée';
      default:
        return '—';
    }
  }

  static Color _statusColor(dynamic v) {
    switch ('$v') {
      case 'programmee':
        return const Color(0xFF1D4ED8);
      case 'effectuee':
        return const Color(0xFF065F46);
      case 'annulee':
        return const Color(0xFF991B1B);
      default:
        return const Color(0xFF6B7280);
    }
  }
}

// ─── Helpers ─────────────────────────────────────────────────────────

double _toDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? 0;
}

int _toInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? 0;
}
