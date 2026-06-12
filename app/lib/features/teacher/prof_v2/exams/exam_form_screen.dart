import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

class ExamFormScreen extends StatefulWidget {
  const ExamFormScreen({super.key, this.examId});
  final String? examId;

  @override
  State<ExamFormScreen> createState() => _ExamFormScreenState();
}

class _ExamFormScreenState extends State<ExamFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titre = TextEditingController();
  final _date = TextEditingController();
  final _duree = TextEditingController(text: '60');
  final _noteMax = TextEditingController(text: '20');
  final _instructions = TextEditingController();
  String? _selectedGroupeId;
  String? _selectedMatiereId;
  bool _saving = false;

  bool get _isEdit => widget.examId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<ProfV2Provider>();
      p.loadGroupes();
      p.loadMatieres();
      if (_isEdit) {
        final e =
            p.exams.where((x) => '${x['id']}' == widget.examId).firstOrNull;
        if (e != null) _fill(e);
      }
    });
  }

  void _fill(Map<String, dynamic> e) {
    _titre.text = '${e['titre'] ?? e['title'] ?? ''}';
    _date.text = '${e['date'] ?? ''}';
    _duree.text = '${e['duree'] ?? 60}';
    _noteMax.text = '${e['note_max'] ?? 20}';
    _instructions.text = '${e['instructions'] ?? ''}';
    _selectedGroupeId =
        e['groupe_id'] != null ? '${e['groupe_id']}' : null;
    _selectedMatiereId =
        e['matiere_id'] != null ? '${e['matiere_id']}' : null;
  }

  @override
  void dispose() {
    _titre.dispose();
    _date.dispose();
    _duree.dispose();
    _noteMax.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final p = context.read<ProfV2Provider>();
    final body = {
      'titre': _titre.text.trim(),
      'title': _titre.text.trim(),
      'date': _date.text.trim(),
      'duree': int.tryParse(_duree.text) ?? 60,
      'note_max': int.tryParse(_noteMax.text) ?? 20,
      'instructions': _instructions.text.trim(),
      if (_selectedGroupeId != null) 'groupe_id': _selectedGroupeId,
      if (_selectedMatiereId != null) 'matiere_id': _selectedMatiereId,
    };
    final ok = _isEdit
        ? await p.updateExam(widget.examId!, body)
        : await p.createExam(body);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Examen enregistré'),
            backgroundColor: ProfUiColors.success),
      );
      context.go('/prof/exams');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfV2Provider>();
    final c = ProfUiColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfPageHeader(
          title: _isEdit ? 'Modifier l\'examen' : 'Créer un examen',
          subtitle: 'Paramètres de l\'évaluation',
        ),
        Expanded(
          child: SingleChildScrollView(
            child: ProfWhiteCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ProfSectionHeader(
                      title: 'Informations de l\'examen',
                      icon: Icons.edit_note_outlined,
                    ),
                    const SizedBox(height: ProfUiSpacing.md),
                    _field('Titre de l\'examen *', _titre,
                        validator: _req),
                    const SizedBox(height: ProfUiSpacing.sm),
                    LayoutBuilder(
                      builder: (ctx, constraints) {
                        final wide = constraints.maxWidth > 600;
                        if (wide) {
                          return Row(children: [
                            Expanded(child: _dateField(ctx)),
                            const SizedBox(width: ProfUiSpacing.md),
                            Expanded(
                                child: _field('Durée (min)', _duree,
                                    keyboardType:
                                        TextInputType.number)),
                            const SizedBox(width: ProfUiSpacing.md),
                            Expanded(
                                child: _field('Note max', _noteMax,
                                    keyboardType:
                                        TextInputType.number)),
                          ]);
                        }
                        return Column(children: [
                          _dateField(ctx),
                          const SizedBox(height: ProfUiSpacing.sm),
                          _field('Durée (min)', _duree,
                              keyboardType: TextInputType.number),
                          const SizedBox(height: ProfUiSpacing.sm),
                          _field('Note max', _noteMax,
                              keyboardType: TextInputType.number),
                        ]);
                      },
                    ),
                    const SizedBox(height: ProfUiSpacing.sm),
                    LayoutBuilder(
                      builder: (ctx, constraints) {
                        final wide = constraints.maxWidth > 600;
                        return wide
                            ? Row(children: [
                                Expanded(
                                    child: _dropdownGroupes(p, c)),
                                const SizedBox(width: ProfUiSpacing.md),
                                Expanded(
                                    child: _dropdownMatieres(p, c)),
                              ])
                            : Column(children: [
                                _dropdownGroupes(p, c),
                                const SizedBox(
                                    height: ProfUiSpacing.sm),
                                _dropdownMatieres(p, c),
                              ]);
                      },
                    ),
                    const SizedBox(height: ProfUiSpacing.sm),
                    _field('Instructions', _instructions,
                        maxLines: 4),
                    const SizedBox(height: ProfUiSpacing.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: () => context.go('/prof/exams'),
                          child: const Text('Annuler'),
                        ),
                        const SizedBox(width: ProfUiSpacing.sm),
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: _saving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white))
                              : Text(_isEdit
                                  ? 'Enregistrer'
                                  : 'Créer'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _field(String label, TextEditingController ctrl,
      {TextInputType? keyboardType,
      int maxLines = 1,
      String? Function(String?)? validator}) {
    final c = ProfUiColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.textSecondary)),
        const SizedBox(height: 6),
        TextFormField(
          controller: ctrl,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: const InputDecoration(isDense: true),
        ),
      ],
    );
  }

  Widget _dateField(BuildContext ctx) {
    final c = ProfUiColors.of(ctx);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Date *',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.textSecondary)),
        const SizedBox(height: 6),
        TextFormField(
          controller: _date,
          readOnly: true,
          decoration: const InputDecoration(
              hintText: 'YYYY-MM-DD',
              isDense: true,
              suffixIcon: Icon(Icons.calendar_today_outlined)),
          validator: _req,
          onTap: () async {
            final picked = await showDatePicker(
              context: ctx,
              initialDate: DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime(2030),
            );
            if (picked != null) {
              _date.text =
                  '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
            }
          },
        ),
      ],
    );
  }

  Widget _dropdownGroupes(ProfV2Provider p, ProfUiPalette c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Groupe',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _selectedGroupeId,
            hint: const Text('Sélectionner un groupe'),
            decoration: const InputDecoration(isDense: true),
            items: [
              const DropdownMenuItem(
                  value: null, child: Text('Tous les groupes')),
              ...p.groupes.map((g) => DropdownMenuItem(
                    value: '${g['id']}',
                    child:
                        Text('${g['nom'] ?? g['name'] ?? '—'}'),
                  )),
            ],
            onChanged: (v) => setState(() => _selectedGroupeId = v),
          ),
        ],
      );

  Widget _dropdownMatieres(ProfV2Provider p, ProfUiPalette c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Matière',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _selectedMatiereId,
            hint: const Text('Sélectionner une matière'),
            decoration: const InputDecoration(isDense: true),
            items: [
              const DropdownMenuItem(
                  value: null, child: Text('Toutes les matières')),
              ...p.matieres.map((m) => DropdownMenuItem(
                    value: '${m['id']}',
                    child:
                        Text('${m['nom'] ?? m['name'] ?? '—'}'),
                  )),
            ],
            onChanged: (v) => setState(() => _selectedMatiereId = v),
          ),
        ],
      );

  String? _req(String? v) =>
      v == null || v.trim().isEmpty ? 'Ce champ est requis' : null;
}
