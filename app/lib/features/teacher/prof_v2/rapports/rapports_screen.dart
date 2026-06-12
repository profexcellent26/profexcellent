import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

// Backward-compat alias
typedef ProfRapportsScreen = RapportsScreen;

class RapportsScreen extends StatefulWidget {
  const RapportsScreen({super.key});

  @override
  State<RapportsScreen> createState() => _RapportsScreenState();
}

class _RapportsScreenState extends State<RapportsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<ProfV2Provider>();
      p.loadRapports();
      p.loadEtudiants();
      p.loadGroupes();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfV2Provider>();
    final c = ProfUiColors.of(context);

    // Merge etudiants with their rapports
    final withReports = p.etudiants.map((e) {
      final rapport = p.rapports
          .where((r) => '${r['etudiant_id']}' == '${e['id']}')
          .firstOrNull;
      return {...e, 'rapport': rapport};
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfPageHeader(
          title: 'Rapports étudiants',
          subtitle: 'Évaluations et statuts de suivi',
          onRefresh: () {
            p.loadRapports();
            p.loadEtudiants();
          },
        ),
        Expanded(
          child: p.loading && p.etudiants.isEmpty
              ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
              : withReports.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.bar_chart_outlined,
                              size: 64,
                              color: ProfUiColors.primary
                                  .withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          Text('Aucun étudiant trouvé',
                              style: TextStyle(
                                  color: c.textSecondary, fontSize: 16)),
                        ],
                      ),
                    )
                  : ProfWhiteCard(
                      padding: EdgeInsets.zero,
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.circular(ProfUiRadius.lg),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(
                                ProfUiColors.primary),
                            headingTextStyle: const TextStyle(
                              color: Color(0xFFFFFFFF),
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                            dataRowMinHeight: 56,
                            columns: const [
                              DataColumn(label: Text('Étudiant')),
                              DataColumn(label: Text('Groupe')),
                              DataColumn(label: Text('Statut séance')),
                              DataColumn(label: Text('Satisfaction')),
                              DataColumn(label: Text('Paiement')),
                              DataColumn(label: Text('Validation')),
                              DataColumn(label: Text('Note')),
                              DataColumn(label: Text('Actions')),
                            ],
                            rows: [
                              for (final e in withReports)
                                DataRow(cells: [
                                  DataCell(Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor:
                                            ProfUiColors.primaryLight,
                                        child: Text(
                                          _initials(e),
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight:
                                                  FontWeight.w700,
                                              color:
                                                  ProfUiColors.primary),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            '${e['prenom'] ?? ''} ${e['nom'] ?? ''}',
                                            style: const TextStyle(
                                                fontWeight:
                                                    FontWeight.w600,
                                                fontSize: 14),
                                          ),
                                        ],
                                      ),
                                    ],
                                  )),
                                  DataCell(Text(
                                      '${e['groupe_nom'] ?? '—'}')),
                                  DataCell(_statusDropdown(
                                      e, 'statut_seance', p)),
                                  DataCell(_statusDropdown(
                                      e, 'satisfaction', p)),
                                  DataCell(_statusDropdown(
                                      e, 'statut_paiement', p)),
                                  DataCell(_statusDropdown(
                                      e, 'validation', p)),
                                  DataCell(_noteField(e, p)),
                                  DataCell(
                                    IconButton(
                                      tooltip: 'Enregistrer rapport',
                                      icon: Icon(Icons.save_outlined,
                                          color: ProfUiColors.primary,
                                          size: 20),
                                      onPressed: () =>
                                          _saveRapport(e, p),
                                    ),
                                  ),
                                ]),
                            ],
                          ),
                        ),
                      ),
                    ),
        ),
      ],
    );
  }

  String _initials(Map<String, dynamic> e) {
    final prenom = '${e['prenom'] ?? ''}';
    final nom = '${e['nom'] ?? ''}';
    return '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}'
        .toUpperCase();
  }

  Widget _statusDropdown(
      Map<String, dynamic> e, String key, ProfV2Provider p) {
    final rapport = e['rapport'] as Map<String, dynamic>?;
    final currentValue = rapport?[key] ?? '';
    final options = <String, List<DropdownMenuItem<String>>>{
      'statut_seance': [
        const DropdownMenuItem(value: '', child: Text('—')),
        const DropdownMenuItem(
            value: 'effectuée', child: Text('Effectuée')),
        const DropdownMenuItem(
            value: 'annulée', child: Text('Annulée')),
      ],
      'satisfaction': [
        const DropdownMenuItem(value: '', child: Text('—')),
        const DropdownMenuItem(
            value: 'satisfait', child: Text('Satisfait')),
        const DropdownMenuItem(
            value: 'non_satisfait', child: Text('Non satisfait')),
      ],
      'statut_paiement': [
        const DropdownMenuItem(value: '', child: Text('—')),
        const DropdownMenuItem(value: 'payé', child: Text('Payé')),
        const DropdownMenuItem(
            value: 'en_attente', child: Text('En attente')),
        const DropdownMenuItem(
            value: 'impayé', child: Text('Impayé')),
      ],
      'validation': [
        const DropdownMenuItem(value: '', child: Text('—')),
        const DropdownMenuItem(
            value: 'validé', child: Text('Validé')),
        const DropdownMenuItem(
            value: 'en_cours', child: Text('En cours')),
        const DropdownMenuItem(
            value: 'échoué', child: Text('Échoué')),
      ],
    };

    return DropdownButton<String>(
      value: options[key]!
              .any((item) => item.value == currentValue)
          ? currentValue
          : '',
      items: options[key]!,
      onChanged: (v) {
        if (!mounted) return;
        setState(() {
          e['rapport'] = {...(rapport ?? {}), key: v ?? ''};
        });
      },
      isDense: true,
      underline: const SizedBox(),
    );
  }

  Widget _noteField(
      Map<String, dynamic> e, ProfV2Provider p) {
    final rapport = e['rapport'] as Map<String, dynamic>?;
    final ctrl = TextEditingController(
        text: '${rapport?['note'] ?? ''}');
    return SizedBox(
      width: 70,
      child: TextFormField(
        controller: ctrl,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          isDense: true,
          hintText: '/20',
          contentPadding:
              EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        ),
        onChanged: (v) {
          e['rapport'] = {...(rapport ?? {}), 'note': v};
        },
      ),
    );
  }

  Future<void> _saveRapport(
      Map<String, dynamic> e, ProfV2Provider p) async {
    final rapport = e['rapport'] as Map<String, dynamic>? ?? {};
    final body = {
      ...rapport,
      'etudiant_id': e['id'],
    };
    final ok = await p.saveRapport(body);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Rapport enregistré'
            : (p.error ?? 'Erreur')),
        backgroundColor:
            ok ? ProfUiColors.success : ProfUiColors.error,
      ),
    );
  }
}
