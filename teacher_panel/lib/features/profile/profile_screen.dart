import 'package:flutter/material.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_shell.dart';
import 'teacher_profile_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _email = TextEditingController();
  final _tel = TextEditingController();
  final _addr = TextEditingController();
  final _ville = TextEditingController();
  String? _niveau;
  String? _matiere;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  final _curPw = TextEditingController();
  final _newPw = TextEditingController();
  final _newPw2 = TextEditingController();
  bool _pwSaving = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this, initialIndex: widget.initialTab.clamp(0, 1));
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final m = await sl<TeacherProfileService>().fetch();
      if (!mounted) return;
      setState(() {
        _prenom.text = '${m['prenom'] ?? ''}';
        _nom.text = '${m['nom'] ?? ''}';
        _email.text = '${m['email'] ?? ''}';
        _tel.text = '${m['telephone'] ?? ''}';
        _addr.text = '${m['adresse'] ?? ''}';
        _ville.text = '${m['ville'] ?? ''}';
        _niveau = (m['niveau_label'] as String?)?.trim().isNotEmpty == true ? m['niveau_label'] as String : null;
        _matiere = (m['matiere_label'] as String?)?.trim().isNotEmpty == true ? m['matiere_label'] as String : null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _prenom.dispose();
    _nom.dispose();
    _email.dispose();
    _tel.dispose();
    _addr.dispose();
    _ville.dispose();
    _curPw.dispose();
    _newPw.dispose();
    _newPw2.dispose();
    super.dispose();
  }

  static const _niveaux = ['Primaire', 'Collège', 'Lycée', 'Université', 'Tous niveaux'];
  static const _matieres = [
    'Mathématiques',
    'Physique',
    'Chimie',
    'Biologie',
    'Arabe',
    'Français',
    'Anglais',
    'Histoire',
    'Informatique',
    'Autre',
  ];

  Future<void> _saveProfile() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await sl<TeacherProfileService>().save({
        'prenom': _prenom.text.trim(),
        'nom': _nom.text.trim(),
        'email': _email.text.trim(),
        'telephone': _tel.text.trim(),
        'adresse': _addr.text.trim(),
        'ville': _ville.text.trim(),
        'niveau_label': _niveau,
        'matiere_label': _matiere,
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil enregistré')));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _savePassword() async {
    setState(() {
      _pwSaving = true;
      _error = null;
    });
    if (_newPw.text != _newPw2.text) {
      setState(() {
        _error = 'Les mots de passe ne correspondent pas';
        _pwSaving = false;
      });
      return;
    }
    try {
      await sl<TeacherProfileService>().changePassword(
        currentPassword: _curPw.text,
        newPassword: _newPw.text,
        confirmPassword: _newPw2.text,
      );
      if (mounted) {
        _curPw.clear();
        _newPw.clear();
        _newPw2.clear();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mot de passe mis à jour')));
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _pwSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Mon profil', style: AppTextStyles.hero(context)),
          TabBar(
            controller: _tabs,
            tabs: const [
              Tab(text: 'Profil'),
              Tab(text: 'Sécurité'),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: const TextStyle(color: AppColors.dangerFg)),
            ),
          SizedBox(
            height: 520,
            child: TabBarView(
              controller: _tabs,
              children: [
                _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        children: [
                          Row(
                            children: [
                              const CircleAvatar(radius: 40, child: Icon(Icons.person, size: 36)),
                              const SizedBox(width: 16),
                              OutlinedButton.icon(
                                onPressed: () {},
                                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                                label: const Text('Photo'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(child: TextField(controller: _prenom, decoration: const InputDecoration(labelText: 'Prénom'))),
                              const SizedBox(width: 12),
                              Expanded(child: TextField(controller: _nom, decoration: const InputDecoration(labelText: 'Nom'))),
                            ],
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            // ignore: deprecated_member_use
                            value: _niveau,
                            decoration: const InputDecoration(labelText: 'Niveau scolaire'),
                            items: [for (final n in _niveaux) DropdownMenuItem(value: n, child: Text(n))],
                            onChanged: (v) => setState(() => _niveau = v),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            // ignore: deprecated_member_use
                            value: _matiere,
                            decoration: const InputDecoration(labelText: 'Matière'),
                            items: [for (final m in _matieres) DropdownMenuItem(value: m, child: Text(m))],
                            onChanged: (v) => setState(() => _matiere = v),
                          ),
                          const SizedBox(height: 12),
                          TextField(controller: _addr, decoration: const InputDecoration(labelText: 'Adresse')),
                          const SizedBox(height: 12),
                          TextField(controller: _ville, decoration: const InputDecoration(labelText: 'Ville')),
                          const SizedBox(height: 12),
                          TextField(controller: _email, decoration: const InputDecoration(labelText: 'Email')),
                          const SizedBox(height: 12),
                          TextField(controller: _tel, decoration: const InputDecoration(labelText: 'Téléphone')),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: _saving ? null : _saveProfile,
                            child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Sauvegarder'),
                          ),
                        ],
                      ),
                ListView(
                  children: [
                    TextField(controller: _curPw, obscureText: true, decoration: const InputDecoration(labelText: 'Mot de passe actuel')),
                    const SizedBox(height: 12),
                    TextField(controller: _newPw, obscureText: true, decoration: const InputDecoration(labelText: 'Nouveau mot de passe')),
                    const SizedBox(height: 12),
                    TextField(controller: _newPw2, obscureText: true, decoration: const InputDecoration(labelText: 'Confirmer')),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _pwSaving ? null : _savePassword,
                      child: _pwSaving
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Changer le mot de passe'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
