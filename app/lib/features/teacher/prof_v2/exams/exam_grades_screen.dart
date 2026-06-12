import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

class ExamGradesScreen extends StatefulWidget {
  final String examId;
  const ExamGradesScreen({super.key, required this.examId});

  @override
  State<ExamGradesScreen> createState() => _ExamGradesScreenState();
}

class _ExamGradesScreenState extends State<ExamGradesScreen> {
  Map<String, double?> _notes = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<ProfV2Provider>();
      p.loadExamGrades(widget.examId);
      p.loadEtudiants();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfV2Provider>();
    final c = ProfUiColors.of(context);

    // Find exam meta
    final exam = p.exams.where((e) => '${e['id']}' == widget.examId).firstOrNull;
    final noteMax = double.tryParse('${exam?['note_max'] ?? '20'}') ?? 20.0;

    final grades = p.examGrades;

    // Sync local state when grades loaded
    for (final g in grades) {
      final sid = '${g['etudiant_id']}';
      if (!_notes.containsKey(sid)) {
        _notes[sid] = double.tryParse('${g['note'] ?? ''}');
      }
    }

    final etudiants = p.etudiants;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfPageHeader(
          title: 'Notes — ${exam?['titre'] ?? 'Examen'}',
          subtitle: 'Saisie des notes (/${noteMax.toStringAsFixed(0)})',
          onRefresh: () => p.loadExamGrades(widget.examId),
        ),
        if (etudiants.isNotEmpty) ...[
          // Summary stats
          _GradeSummary(
            notes: _notes.values
                .whereType<double>()
                .toList(),
            noteMax: noteMax,
          ),
          const SizedBox(height: ProfUiSpacing.sm),
        ],
        Expanded(
          child: etudiants.isEmpty
              ? Center(
                  child: Text('Aucun étudiant',
                      style: TextStyle(color: c.textSecondary)))
              : ProfWhiteCard(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(ProfUiRadius.lg),
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(
                                  ProfUiColors.primary),
                              headingTextStyle: const TextStyle(
                                color: Color(0xFFFFFFFF),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                              dataRowMinHeight: 56,
                              columns: [
                                const DataColumn(
                                    label: Text('Étudiant')),
                                DataColumn(
                                    label: Text(
                                        'Note (/${noteMax.toStringAsFixed(0)})')),
                                const DataColumn(
                                    label: Text('Mention')),
                              ],
                              rows: [
                                for (final e in etudiants)
                                  _buildRow(e, noteMax),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(ProfUiSpacing.md),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              FilledButton.icon(
                                onPressed:
                                    _saving ? null : () => _saveAll(p),
                                icon: _saving
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFFFFFFFF),
                                        ))
                                    : const Icon(Icons.save_outlined,
                                        size: 18),
                                label: const Text('Enregistrer toutes les notes'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  DataRow _buildRow(Map<String, dynamic> e, double noteMax) {
    final sid = '${e['id']}';
    final note = _notes[sid];
    return DataRow(cells: [
      DataCell(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: ProfUiColors.primaryLight,
            child: Text(
              _initials(e),
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: ProfUiColors.primary),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${e['prenom'] ?? ''} ${e['nom'] ?? ''}',
            style: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ],
      )),
      DataCell(
        SizedBox(
          width: 100,
          child: TextFormField(
            initialValue: note?.toString() ?? '',
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              isDense: true,
              suffixText: '/${noteMax.toStringAsFixed(0)}',
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) {
              setState(() {
                _notes[sid] = double.tryParse(v);
              });
            },
          ),
        ),
      ),
      DataCell(_MentionBadge(note: note, noteMax: noteMax)),
    ]);
  }

  Future<void> _saveAll(ProfV2Provider p) async {
    setState(() => _saving = true);
    final grades = _notes.entries
        .where((e) => e.value != null)
        .map((e) => {'etudiant_id': e.key, 'note': e.value})
        .toList();
    final ok = await p.saveExamGrades(widget.examId, grades);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Notes enregistrées' : (p.error ?? 'Erreur')),
      backgroundColor: ok ? ProfUiColors.success : ProfUiColors.error,
    ));
  }

  String _initials(Map<String, dynamic> e) {
    final p = '${e['prenom'] ?? ''}';
    final n = '${e['nom'] ?? ''}';
    return '${p.isNotEmpty ? p[0] : ''}${n.isNotEmpty ? n[0] : ''}'
        .toUpperCase();
  }
}

class _GradeSummary extends StatelessWidget {
  const _GradeSummary(
      {required this.notes, required this.noteMax});
  final List<double> notes;
  final double noteMax;

  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) return const SizedBox();
    final avg = notes.reduce((a, b) => a + b) / notes.length;
    final max = notes.reduce((a, b) => a > b ? a : b);
    final min = notes.reduce((a, b) => a < b ? a : b);
    final passCount = notes.where((n) => n >= noteMax / 2).length;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _SummaryChip(
              label: 'Moyenne',
              value: avg.toStringAsFixed(1),
              color: ProfUiColors.primary),
          _SummaryChip(
              label: 'Max', value: max.toString(), color: ProfUiColors.success),
          _SummaryChip(
              label: 'Min', value: min.toString(), color: ProfUiColors.error),
          _SummaryChip(
              label: 'Admis',
              value: '$passCount/${notes.length}',
              color: ProfUiColors.success),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip(
      {required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8, bottom: 8),
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(ProfUiRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: color)),
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: ProfUiColors.textSecondary)),
        ],
      ),
    );
  }
}

class _MentionBadge extends StatelessWidget {
  const _MentionBadge({required this.note, required this.noteMax});
  final double? note;
  final double noteMax;

  @override
  Widget build(BuildContext context) {
    if (note == null) return const Text('—');
    final pct = note! / noteMax * 100;
    String label;
    Color color;
    if (pct >= 90) {
      label = 'Excellent';
      color = ProfUiColors.success;
    } else if (pct >= 75) {
      label = 'Très bien';
      color = const Color(0xFF059669);
    } else if (pct >= 60) {
      label = 'Bien';
      color = ProfUiColors.primary;
    } else if (pct >= 50) {
      label = 'Passable';
      color = ProfUiColors.warning;
    } else {
      label = 'Insuffisant';
      color = ProfUiColors.error;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w600, color: color)),
    );
  }
}
