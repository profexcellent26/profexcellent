import 'package:flutter/material.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/screen_header.dart';
import 'salaries_service.dart';

class SalariesScreen extends StatefulWidget {
  const SalariesScreen({super.key});

  @override
  State<SalariesScreen> createState() => _SalariesScreenState();
}

class _SalariesScreenState extends State<SalariesScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;
  String? _detailMonth;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await sl<SalariesService>().fetch();
      if (mounted) setState(() => _data = raw);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cur = _data?['current_month'] as Map<String, dynamic>? ?? {};
    final hist = (_data?['history'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: 'Salaires',
            actions: [
              TextButton.icon(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh, size: 18), label: const Text('Actualiser')),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: const TextStyle(color: AppColors.dangerFg)),
            ),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()))
          else ...[
            _HeaderCard(current: cur),
            const SizedBox(height: 16),
            _StatsRow(current: cur),
            const SizedBox(height: 24),
            Text('Historique mensuel', style: AppTextStyles.sectionTitle(context)),
            const SizedBox(height: 12),
            ...[
              for (final h in hist)
                Card(
                  child: ListTile(
                    title: Text('${h['mois']}'),
                    subtitle: Text('Brut ${h['total_brut']} · Bénéfice ${h['benefice_prof']}'),
                    trailing: Chip(
                      label: Text((h['statut'] as String?) == 'paid' ? 'Payé' : 'En attente'),
                      backgroundColor: (h['statut'] as String?) == 'paid' ? AppColors.successBg : AppColors.warningBg,
                    ),
                    onTap: () => setState(() => _detailMonth = '${h['mois']}'),
                  ),
                ),
            ],
            if (_detailMonth != null) ...[
              const SizedBox(height: 16),
              Text('Détail $_detailMonth', style: AppTextStyles.sectionTitle(context)),
              _MonthDetail(month: _detailMonth!, current: cur),
            ],
          ],
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.current});

  final Map<String, dynamic> current;

  @override
  Widget build(BuildContext context) {
    final statut = (current['statut'] as String?) ?? 'pending';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mois en cours', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13)),
                const SizedBox(height: 6),
                Text(
                  '${current['benefice_prof'] ?? 0} DH',
                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700),
                ),
                Text('Votre bénéfice', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12)),
              ],
            ),
          ),
          Chip(
            label: Text(statut == 'paid' ? 'Payé' : 'En attente', style: const TextStyle(color: AppColors.primary)),
            backgroundColor: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.current});

  final Map<String, dynamic> current;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _mini('Total brut', '${current['total_brut'] ?? 0}')),
        const SizedBox(width: 12),
        Expanded(child: _mini('Mon bénéfice', '${current['benefice_prof'] ?? 0}')),
        const SizedBox(width: 12),
        Expanded(child: _mini('Plateforme', '${current['benefice_plateforme'] ?? 0}')),
      ],
    );
  }

  Widget _mini(String t, String v) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppDecorations.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: 4),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        ],
      ),
    );
  }
}

class _MonthDetail extends StatelessWidget {
  const _MonthDetail({required this.month, required this.current});

  final String month;
  final Map<String, dynamic> current;

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> entries;
    if (month == '${current['mois']}') {
      entries = (current['entries'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    } else {
      entries = [];
    }
    if (entries.isEmpty) {
      return Text('Ouvrez le mois courant pour le détail par élève.', style: AppTextStyles.muted(context));
    }
    double tb = 0, tp = 0, tpl = 0;
    for (final e in entries) {
      tb += (e['prix_brut'] as num?)?.toDouble() ?? 0;
      tp += (e['benefice_prof'] as num?)?.toDouble() ?? 0;
      tpl += (e['benefice_plateforme'] as num?)?.toDouble() ?? 0;
    }
    return Container(
      decoration: AppDecorations.card(),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Élève')),
            DataColumn(label: Text('Prix brut')),
            DataColumn(label: Text('Sessions')),
            DataColumn(label: Text('Mon bénéfice')),
            DataColumn(label: Text('Plateforme')),
          ],
          rows: [
            for (final e in entries)
              DataRow(
                cells: [
                  DataCell(Text('${e['student_name']}')),
                  DataCell(Text('${e['prix_brut']}')),
                  DataCell(Text('${e['nombre_sessions']}')),
                  DataCell(Text('${e['benefice_prof']}')),
                  DataCell(Text('${e['benefice_plateforme']}')),
                ],
              ),
            DataRow(
              cells: [
                const DataCell(Text('Total', style: TextStyle(fontWeight: FontWeight.w600))),
                DataCell(Text(tb.toStringAsFixed(2))),
                const DataCell(Text('')),
                DataCell(Text(tp.toStringAsFixed(2))),
                DataCell(Text(tpl.toStringAsFixed(2))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
