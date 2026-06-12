import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

// Backward-compat alias
typedef ProfSeanceFormScreen = SeanceFormScreen;

class SeanceFormScreen extends StatefulWidget {
  const SeanceFormScreen({super.key, this.seanceId});
  final String? seanceId;

  @override
  State<SeanceFormScreen> createState() => _SeanceFormScreenState();
}

class _SeanceFormScreenState extends State<SeanceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _date = TextEditingController();
  final _heureDebut = TextEditingController();
  final _heureFin = TextEditingController();
  final _notes = TextEditingController();
  String? _selectedGroupeId;
  String? _selectedMatiereId;
  String _statut = 'programmee';
  bool _saving = false;

  bool get _isEdit => widget.seanceId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<ProfV2Provider>();
      p.loadGroupes();
      p.loadMatieres();
      if (_isEdit) {
        final s = p.seances
            .where((x) => '${x['id']}' == widget.seanceId)
            .firstOrNull;
        if (s != null) _fillForm(s);
      }
    });
  }

  void _fillForm(Map<String, dynamic> s) {
    _date.text = '${s['date'] ?? ''}';
    _heureDebut.text = '${s['heure_debut'] ?? ''}';
    _heureFin.text = '${s['heure_fin'] ?? ''}';
    _notes.text = '${s['notes'] ?? ''}';
    _selectedGroupeId =
        s['groupe_id'] != null ? '${s['groupe_id']}' : null;
    _selectedMatiereId =
        s['matiere_id'] != null ? '${s['matiere_id']}' : null;
    _statut = '${s['statut'] ?? 'programmee'}';
  }

  @override
  void dispose() {
    _date.dispose();
    _heureDebut.dispose();
    _heureFin.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final p = context.read<ProfV2Provider>();
    final body = {
      'date': _date.text.trim(),
      'heure_debut': _heureDebut.text.trim(),
      'heure_fin': _heureFin.text.trim(),
      'notes': _notes.text.trim(),
      'statut': _statut,
      if (_selectedGroupeId != null) 'groupe_id': _selectedGroupeId,
      if (_selectedMatiereId != null) 'matiere_id': _selectedMatiereId,
    };
    final ok = _isEdit
        ? await p.updateSeance(widget.seanceId!, body)
        : await p.createSeance(body);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              _isEdit ? 'Séance modifiée' : 'Séance planifiée avec succès'),
          backgroundColor: ProfUiColors.success,
        ),
      );
      context.go('/prof/seances');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(p.error ?? 'Erreur lors de l\'enregistrement'),
          backgroundColor: ProfUiColors.error,
        ),
      );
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
          title: _isEdit ? 'Modifier la séance' : 'Planifier une séance',
          subtitle: 'Définir les détails de la séance',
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
                      title: 'Informations de la séance',
                      icon: Icons.calendar_today_outlined,
                    ),
                    const SizedBox(height: ProfUiSpacing.md),
                    LayoutBuilder(
                      builder: (ctx, constraints) {
                        final wide = constraints.maxWidth > 600;
                        return Column(
                          children: [
                            if (wide)
                              Row(children: [
                                Expanded(
                                    child: _dropdownGroupes(p, c)),
                                const SizedBox(width: ProfUiSpacing.md),
                                Expanded(
                                    child: _dropdownMatieres(p, c)),
                              ])
                            else ...[
                              _dropdownGroupes(p, c),
                              const SizedBox(
                                  height: ProfUiSpacing.sm),
                              _dropdownMatieres(p, c),
                            ],
                            const SizedBox(height: ProfUiSpacing.sm),
                            if (wide)
                              Row(children: [
                                Expanded(child: _dateField(ctx)),
                                const SizedBox(width: ProfUiSpacing.md),
                                Expanded(
                                    child: _statutDropdown(c)),
                              ])
                            else ...[
                              _dateField(ctx),
                              const SizedBox(
                                  height: ProfUiSpacing.sm),
                              _statutDropdown(c),
                            ],
                            const SizedBox(height: ProfUiSpacing.sm),
                            if (wide)
                              Row(children: [
                                Expanded(
                                    child: _timeField('Heure début *',
                                        _heureDebut)),
                                const SizedBox(width: ProfUiSpacing.md),
                                Expanded(
                                    child: _timeField(
                                        'Heure fin', _heureFin)),
                              ])
                            else ...[
                              _timeField(
                                  'Heure début *', _heureDebut),
                              const SizedBox(
                                  height: ProfUiSpacing.sm),
                              _timeField('Heure fin', _heureFin),
                            ],
                            const SizedBox(height: ProfUiSpacing.sm),
                            Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text('Notes',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: c.textSecondary)),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _notes,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Remarques ou informations complémentaires…',
                                    isDense: true,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: ProfUiSpacing.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: () => context.go('/prof/seances'),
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
                                  : 'Planifier'),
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
                  value: null, child: Text('Aucun groupe')),
              ...p.groupes.map((g) => DropdownMenuItem(
                    value: '${g['id']}',
                    child: Text('${g['nom'] ?? g['name'] ?? '—'}'),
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
                  value: null, child: Text('Aucune matière')),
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
            suffixIcon: Icon(Icons.calendar_today_outlined),
          ),
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'Requis' : null,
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

  Widget _timeField(String label, TextEditingController ctrl) {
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
          readOnly: true,
          decoration: const InputDecoration(
            hintText: 'HH:MM',
            isDense: true,
            suffixIcon: Icon(Icons.access_time_outlined),
          ),
          validator: label.contains('*')
              ? (v) => v == null || v.trim().isEmpty ? 'Requis' : null
              : null,
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.now(),
            );
            if (picked != null) {
              ctrl.text =
                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
            }
          },
        ),
      ],
    );
  }

  Widget _statutDropdown(ProfUiPalette c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Statut',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _statut,
            decoration: const InputDecoration(isDense: true),
            items: const [
              DropdownMenuItem(
                  value: 'programmee',
                  child: Text('Programmée')),
              DropdownMenuItem(
                  value: 'effectuee',
                  child: Text('Effectuée')),
              DropdownMenuItem(
                  value: 'annulee', child: Text('Annulée')),
            ],
            onChanged: (v) => setState(() => _statut = v ?? 'programmee'),
          ),
        ],
      );
}
