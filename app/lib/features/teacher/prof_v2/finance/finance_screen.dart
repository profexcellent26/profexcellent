import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfV2Provider>().loadFinance();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfV2Provider>();
    final fin = p.finance ?? {};

    final totalRevenu = _toDouble(fin['total_revenu']);
    final totalPaiements = _toDouble(fin['total_paiements']);
    final totalTransferts = _toDouble(fin['total_transferts']);
    final profits = _toDouble(fin['profits']);
    final nbEtudiants = _toInt(fin['nb_etudiants']);
    final nbSeances = _toInt(fin['nb_seances']);
    final prixParEtudiant = _toDouble(fin['prix_par_etudiant']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfPageHeader(
          title: 'Finance',
          subtitle: 'Revenus, paiements et transferts',
          onRefresh: () => p.loadFinance(),
          actions: [
            FilledButton.icon(
              onPressed: () => _showConfigDialog(context, fin, p),
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('Configurer'),
            ),
          ],
        ),
        // KPI cards
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FinanceKpiCard(
                label: 'Revenu total',
                value: '${totalRevenu.toStringAsFixed(0)} DA',
                icon: Icons.account_balance_wallet_outlined,
                color: ProfUiColors.primary,
              ),
              _FinanceKpiCard(
                label: 'Paiements reçus',
                value: '${totalPaiements.toStringAsFixed(0)} DA',
                icon: Icons.payments_outlined,
                color: ProfUiColors.success,
              ),
              _FinanceKpiCard(
                label: 'Transferts',
                value: '${totalTransferts.toStringAsFixed(0)} DA',
                icon: Icons.swap_horiz_rounded,
                color: ProfUiColors.secondary,
              ),
              _FinanceKpiCard(
                label: 'Profits nets',
                value: '${profits.toStringAsFixed(0)} DA',
                icon: Icons.trending_up_rounded,
                color: profits >= 0 ? ProfUiColors.success : ProfUiColors.error,
              ),
            ],
          ),
        ),
        const SizedBox(height: ProfUiSpacing.md),
        // Config summary
        ProfWhiteCard(
          child: Row(
            children: [
              _ConfigChip(
                  label: 'Étudiants', value: '$nbEtudiants'),
              const SizedBox(width: ProfUiSpacing.md),
              _ConfigChip(
                  label: 'Séances', value: '$nbSeances'),
              const SizedBox(width: ProfUiSpacing.md),
              _ConfigChip(
                  label: 'Prix/étudiant',
                  value: '${prixParEtudiant.toStringAsFixed(0)} DA'),
            ],
          ),
        ),
        const SizedBox(height: ProfUiSpacing.md),
        // Tabs: Transactions | Graphiques
        ProfWhiteCard(
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TabBar(
                controller: _tab,
                labelColor: ProfUiColors.primary,
                unselectedLabelColor: ProfUiColors.textSecondary,
                indicatorColor: ProfUiColors.primary,
                tabs: const [
                  Tab(icon: Icon(Icons.list_alt_rounded), text: 'Transactions'),
                  Tab(
                      icon: Icon(Icons.bar_chart_rounded),
                      text: 'Graphiques'),
                ],
              ),
              SizedBox(
                height: 400,
                child: TabBarView(
                  controller: _tab,
                  children: [
                    _TransactionsList(transactions: List<Map<String, dynamic>>.from(fin['transactions'] ?? [])),
                    _FinanceCharts(
                      monthly: List<Map<String, dynamic>>.from(fin['monthly'] ?? []),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showConfigDialog(
      BuildContext context, Map<String, dynamic> fin, ProfV2Provider p) async {
    final nbCtrl = TextEditingController(
        text: '${fin['nb_etudiants'] ?? ''}');
    final seancesCtrl = TextEditingController(
        text: '${fin['nb_seances'] ?? ''}');
    final prixCtrl = TextEditingController(
        text: '${fin['prix_par_etudiant'] ?? ''}');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configuration finance'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DialogField(
                label: 'Nombre d\'étudiants',
                controller: nbCtrl,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              _DialogField(
                label: 'Nombre de séances',
                controller: seancesCtrl,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              _DialogField(
                label: 'Prix par étudiant (DA)',
                controller: prixCtrl,
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler')),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await p.updateFinanceConfig({
                'nb_etudiants': int.tryParse(nbCtrl.text) ?? 0,
                'nb_seances': int.tryParse(seancesCtrl.text) ?? 0,
                'prix_par_etudiant': double.tryParse(prixCtrl.text) ?? 0.0,
              });
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  static double _toDouble(dynamic v) =>
      double.tryParse('$v') ?? 0.0;
  static int _toInt(dynamic v) => int.tryParse('$v') ?? 0;
}

class _FinanceKpiCard extends StatelessWidget {
  const _FinanceKpiCard({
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
    return Container(
      width: 200,
      margin: const EdgeInsets.only(
          right: ProfUiSpacing.sm, bottom: ProfUiSpacing.sm),
      child: ProfStatCard(
        label: label,
        value: value,
        icon: icon,
        iconColor: color,
      ),
    );
  }
}

class _ConfigChip extends StatelessWidget {
  const _ConfigChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                color: ProfUiColors.of(context).textSecondary)),
        Text(value,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: ProfUiColors.primary)),
      ],
    );
  }
}

class _TransactionsList extends StatelessWidget {
  const _TransactionsList({required this.transactions});
  final List<Map<String, dynamic>> transactions;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    if (transactions.isEmpty) {
      return Center(
        child: Text('Aucune transaction',
            style: TextStyle(color: c.textSecondary)),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(ProfUiSpacing.sm),
      itemCount: transactions.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: c.borderColor),
      itemBuilder: (ctx, i) {
        final t = transactions[i];
        final amount = double.tryParse('${t['montant'] ?? '0'}') ?? 0.0;
        final isPositive = amount >= 0;
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: isPositive
                ? ProfUiColors.successLight
                : ProfUiColors.error.withValues(alpha: 0.1),
            child: Icon(
              isPositive
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: isPositive ? ProfUiColors.success : ProfUiColors.error,
              size: 18,
            ),
          ),
          title: Text('${t['description'] ?? '—'}'),
          subtitle: Text('${t['date'] ?? ''}',
              style: TextStyle(fontSize: 12, color: c.textSecondary)),
          trailing: Text(
            '${isPositive ? '+' : ''}${amount.toStringAsFixed(0)} DA',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: isPositive ? ProfUiColors.success : ProfUiColors.error,
            ),
          ),
        );
      },
    );
  }
}

class _FinanceCharts extends StatelessWidget {
  const _FinanceCharts({required this.monthly});
  final List<Map<String, dynamic>> monthly;

  @override
  Widget build(BuildContext context) {
    if (monthly.isEmpty) {
      return Center(
        child: Text('Aucune donnée graphique',
            style: TextStyle(
                color: ProfUiColors.of(context).textSecondary)),
      );
    }
    final spots = monthly.asMap().entries.map((e) {
      final v = double.tryParse('${e.value['montant'] ?? '0'}') ?? 0.0;
      return FlSpot(e.key.toDouble(), v);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(ProfUiSpacing.md),
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: true),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 50),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, meta) {
                  const months = [
                    'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun',
                    'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'
                  ];
                  final idx = v.toInt();
                  if (idx < 0 || idx >= monthly.length) {
                    return const SizedBox();
                  }
                  final mNum = int.tryParse(
                      '${monthly[idx]['mois'] ?? '${idx + 1}'}');
                  final label = (mNum != null &&
                          mNum >= 1 &&
                          mNum <= 12)
                      ? months[mNum - 1]
                      : '${idx + 1}';
                  return Text(label,
                      style: const TextStyle(fontSize: 10));
                },
              ),
            ),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: ProfUiColors.primary,
              barWidth: 3,
              belowBarData: BarAreaData(
                show: true,
                color: ProfUiColors.primary.withValues(alpha: 0.15),
              ),
              dotData: const FlDotData(show: true),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogField extends StatelessWidget {
  const _DialogField({
    required this.label,
    required this.controller,
    this.keyboardType = TextInputType.text,
  });
  final String label;
  final TextEditingController controller;
  final TextInputType keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
