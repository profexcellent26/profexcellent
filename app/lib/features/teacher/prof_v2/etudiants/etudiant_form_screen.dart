import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

class EtudiantFormScreen extends StatefulWidget {
  const EtudiantFormScreen({super.key, this.etudiantId});
  final String? etudiantId;

  @override
  State<EtudiantFormScreen> createState() => _EtudiantFormScreenState();
}

class _EtudiantFormScreenState extends State<EtudiantFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _email = TextEditingController();
  final _telephone = TextEditingController();
  final _dateNaissance = TextEditingController();
  final _adresse = TextEditingController();
  String? _selectedGroupeId;
  bool _saving = false;

  bool get _isEdit => widget.etudiantId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<ProfV2Provider>();
      p.loadGroupes();
      if (_isEdit) {
        final e = p.etudiants
            .where((x) => '${x['id']}' == widget.etudiantId)
            .firstOrNull;
        if (e != null) _fillForm(e);
      }
    });
  }

  void _fillForm(Map<String, dynamic> e) {
    _prenom.text = '${e['prenom'] ?? ''}';
    _nom.text = '${e['nom'] ?? ''}';
    _email.text = '${e['email'] ?? ''}';
    _telephone.text = '${e['telephone'] ?? ''}';
    _dateNaissance.text = '${e['date_naissance'] ?? ''}';
    _adresse.text = '${e['adresse'] ?? ''}';
    _selectedGroupeId = e['groupe_id'] != null ? '${e['groupe_id']}' : null;
  }

  @override
  void dispose() {
    _prenom.dispose();
    _nom.dispose();
    _email.dispose();
    _telephone.dispose();
    _dateNaissance.dispose();
    _adresse.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final p = context.read<ProfV2Provider>();
    final body = {
      'prenom': _prenom.text.trim(),
      'nom': _nom.text.trim(),
      'email': _email.text.trim(),
      'telephone': _telephone.text.trim(),
      'date_naissance': _dateNaissance.text.trim(),
      'adresse': _adresse.text.trim(),
      if (_selectedGroupeId != null) 'groupe_id': _selectedGroupeId,
    };
    final ok = _isEdit
        ? await p.updateEtudiant(widget.etudiantId!, body)
        : await p.createEtudiant(body);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEdit
              ? 'Étudiant modifié avec succès'
              : 'Étudiant ajouté avec succès'),
          backgroundColor: ProfUiColors.success,
        ),
      );
      context.go('/prof/etudiants');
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
          title: _isEdit ? 'Modifier l\'étudiant' : 'Ajouter un étudiant',
          subtitle: _isEdit
              ? 'Mettre à jour les informations'
              : 'Remplir les informations de l\'étudiant',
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
                      title: 'Informations personnelles',
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: ProfUiSpacing.md),
                    LayoutBuilder(
                      builder: (ctx, constraints) {
                        final wide = constraints.maxWidth > 600;
                        final fields = [
                          _field('Prénom *', _prenom,
                              validator: _required),
                          _field('Nom *', _nom,
                              validator: _required),
                          _field('Email', _email,
                              keyboardType: TextInputType.emailAddress),
                          _field('Téléphone', _telephone,
                              keyboardType: TextInputType.phone),
                          _field('Date de naissance', _dateNaissance,
                              hint: 'YYYY-MM-DD'),
                          _field('Adresse', _adresse, maxLines: 2),
                        ];
                        if (wide) {
                          return Column(
                            children: [
                              for (var i = 0; i < fields.length; i += 2)
                                Padding(
                                  padding: const EdgeInsets.only(
                                      bottom: ProfUiSpacing.sm),
                                  child: Row(
                                    children: [
                                      Expanded(child: fields[i]),
                                      if (i + 1 < fields.length) ...[
                                        const SizedBox(
                                            width: ProfUiSpacing.md),
                                        Expanded(child: fields[i + 1]),
                                      ],
                                    ],
                                  ),
                                ),
                            ],
                          );
                        }
                        return Column(
                          children: fields
                              .map((f) => Padding(
                                    padding: const EdgeInsets.only(
                                        bottom: ProfUiSpacing.sm),
                                    child: f,
                                  ))
                              .toList(),
                        );
                      },
                    ),
                    const SizedBox(height: ProfUiSpacing.sm),
                    // Groupe
                    if (p.groupes.isNotEmpty) ...[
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
                                child: Text(
                                    '${g['nom'] ?? g['name'] ?? '—'}'),
                              )),
                        ],
                        onChanged: (v) =>
                            setState(() => _selectedGroupeId = v),
                      ),
                    ],
                    const SizedBox(height: ProfUiSpacing.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: () => context.go('/prof/etudiants'),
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
                              : Text(_isEdit ? 'Enregistrer' : 'Ajouter'),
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

  Widget _field(
    String label,
    TextEditingController ctrl, {
    String? hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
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
          decoration: InputDecoration(
            hintText: hint,
            isDense: true,
          ),
          validator: validator,
        ),
      ],
    );
  }

  String? _required(String? v) {
    if (v == null || v.trim().isEmpty) return 'Ce champ est requis';
    return null;
  }
}
