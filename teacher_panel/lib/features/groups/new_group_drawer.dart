import 'package:flutter/material.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_drawer.dart';
import 'services/groups_service.dart';

class NewGroupDrawer extends StatefulWidget {
  const NewGroupDrawer({super.key, this.onCreated});

  final VoidCallback? onCreated;

  @override
  State<NewGroupDrawer> createState() => _NewGroupDrawerState();
}

class _NewGroupDrawerState extends State<NewGroupDrawer> {
  final _name = TextEditingController();
  int? _niveauId;
  int? _matiereId;
  String _typeCours = 'presentiel';
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _niveaux = const [];
  List<Map<String, dynamic>> _matieres = const [];

  @override
  void initState() {
    super.initState();
    _loadMeta();
  }

  Future<void> _loadMeta() async {
    try {
      final svc = sl<GroupsService>();
      final n = await svc.metaNiveaux();
      final m = await svc.metaMatieres();
      if (mounted) {
        setState(() {
          _niveaux = n;
          _matieres = m;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _loading = true;
    });
    if (_name.text.trim().length < 2) {
      setState(() {
        _loading = false;
        _error = 'Nom du groupe requis (2 caractères min.)';
      });
      return;
    }
    if (_niveauId == null) {
      setState(() {
        _loading = false;
        _error = 'Choisissez un niveau';
      });
      return;
    }
    try {
      await sl<GroupsService>().create({
        'nom': _name.text.trim(),
        'niveau_id': _niveauId,
        'type_cours': _typeCours,
        if (_matiereId != null) 'matiere_id': _matiereId,
      });
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onCreated?.call();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Groupe créé')));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppRightDrawer(
      title: 'Nouveau groupe',
      subtitle: 'Créer un groupe pour vos élèves',
      actions: [
        OutlinedButton(
          onPressed: _loading ? null : () => Navigator.of(context).maybePop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Créer'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!, style: const TextStyle(color: AppColors.dangerFg, fontSize: 13)),
            ),
          FormSection(
            label: 'Nom du groupe',
            child: TextField(
              controller: _name,
              decoration: const InputDecoration(hintText: 'ex. 2BAC C — Maths'),
            ),
          ),
          FormSection(
            label: 'Niveau',
            child: DropdownButtonFormField<int>(
              // ignore: deprecated_member_use
              value: _niveauId,
              hint: const Text('Sélectionner'),
              items: [
                for (final n in _niveaux)
                  DropdownMenuItem(
                    value: (n['id'] as num?)?.toInt(),
                    child: Text('${n['nom'] ?? n['nom_fr'] ?? ''}', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _niveauId = v),
            ),
          ),
          FormSection(
            label: 'Matière (optionnel)',
            child: DropdownButtonFormField<int?>(
              // ignore: deprecated_member_use
              value: _matiereId,
              hint: const Text('—'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('—')),
                for (final m in _matieres)
                  DropdownMenuItem(
                    value: (m['id'] as num?)?.toInt(),
                    child: Text('${m['nom'] ?? ''}', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _matiereId = v),
            ),
          ),
          FormSection(
            label: 'Type de cours',
            child: DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _typeCours,
              items: const [
                DropdownMenuItem(value: 'presentiel', child: Text('Présentiel')),
                DropdownMenuItem(value: 'distance', child: Text('À distance')),
                DropdownMenuItem(value: 'domicile', child: Text('À domicile')),
                DropdownMenuItem(value: 'individuel', child: Text('Individuel')),
                DropdownMenuItem(value: 'groupe', child: Text('Groupe')),
              ],
              onChanged: (v) => setState(() => _typeCours = v ?? 'presentiel'),
            ),
          ),
        ],
      ),
    );
  }
}
