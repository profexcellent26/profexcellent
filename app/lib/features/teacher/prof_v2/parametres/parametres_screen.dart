import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

class ParametresScreen extends StatefulWidget {
  const ParametresScreen({super.key});

  @override
  State<ParametresScreen> createState() => _ParametresScreenState();
}

class _ParametresScreenState extends State<ParametresScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfV2Provider>().loadProfile();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfPageHeader(
          title: 'Paramètres',
          subtitle: 'Profil, sécurité et langue',
        ),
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
                  Tab(icon: Icon(Icons.person_outline), text: 'Profil'),
                  Tab(
                      icon: Icon(Icons.lock_outline),
                      text: 'Mot de passe'),
                  Tab(icon: Icon(Icons.language), text: 'Langue'),
                ],
              ),
              SizedBox(
                height: 600,
                child: TabBarView(
                  controller: _tab,
                  children: const [
                    _ProfileTab(),
                    _PasswordTab(),
                    _LanguageTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Profile Tab ──────────────────────────────────────────────────────────────
class _ProfileTab extends StatefulWidget {
  const _ProfileTab();

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _prenomCtrl;
  late final TextEditingController _nomCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _telCtrl;
  late final TextEditingController _matiereCtrl;
  late final TextEditingController _etablissementCtrl;
  late final TextEditingController _villeCtrl;
  late final TextEditingController _adresseCtrl;
  late final TextEditingController _cpCtrl;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _prenomCtrl = TextEditingController();
    _nomCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _telCtrl = TextEditingController();
    _matiereCtrl = TextEditingController();
    _etablissementCtrl = TextEditingController();
    _villeCtrl = TextEditingController();
    _adresseCtrl = TextEditingController();
    _cpCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _prenomCtrl.dispose();
    _nomCtrl.dispose();
    _emailCtrl.dispose();
    _telCtrl.dispose();
    _matiereCtrl.dispose();
    _etablissementCtrl.dispose();
    _villeCtrl.dispose();
    _adresseCtrl.dispose();
    _cpCtrl.dispose();
    super.dispose();
  }

  void _populate(Map<String, dynamic> profile) {
    if (_initialized) return;
    _initialized = true;
    _prenomCtrl.text = '${profile['prenom'] ?? ''}';
    _nomCtrl.text = '${profile['nom'] ?? ''}';
    _emailCtrl.text = '${profile['email'] ?? ''}';
    _telCtrl.text = '${profile['telephone'] ?? ''}';
    _matiereCtrl.text = '${profile['matiere'] ?? ''}';
    _etablissementCtrl.text = '${profile['etablissement'] ?? ''}';
    _villeCtrl.text = '${profile['ville'] ?? ''}';
    _adresseCtrl.text = '${profile['adresse'] ?? ''}';
    _cpCtrl.text = '${profile['code_postal'] ?? ''}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfV2Provider>();
    if (p.profile != null) _populate(p.profile!);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(ProfUiSpacing.lg),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            // Avatar
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: ProfUiColors.primaryLight,
                    backgroundImage: p.profile?['avatar_url'] != null
                        ? NetworkImage('${p.profile!['avatar_url']}')
                        : null,
                    child: p.profile?['avatar_url'] == null
                        ? const Icon(Icons.person,
                            size: 52, color: ProfUiColors.primary)
                        : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: ProfUiColors.primary,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.camera_alt,
                            size: 16, color: Color(0xFFFFFFFF)),
                        onPressed: () {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: ProfUiSpacing.lg),
            // Two-col form
            _TwoColRow(
              left: _Field(
                  label: 'Prénom',
                  controller: _prenomCtrl,
                  validator: _required),
              right: _Field(
                  label: 'Nom', controller: _nomCtrl, validator: _required),
            ),
            const SizedBox(height: 16),
            _TwoColRow(
              left: _Field(
                  label: 'Email',
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress),
              right: _Field(
                  label: 'Téléphone',
                  controller: _telCtrl,
                  keyboardType: TextInputType.phone),
            ),
            const SizedBox(height: 16),
            _TwoColRow(
              left: _Field(
                  label: 'Matière enseignée', controller: _matiereCtrl),
              right: _Field(
                  label: 'Établissement', controller: _etablissementCtrl),
            ),
            const SizedBox(height: 16),
            _TwoColRow(
              left: _Field(label: 'Ville', controller: _villeCtrl),
              right: _Field(
                  label: 'Code postal',
                  controller: _cpCtrl,
                  keyboardType: TextInputType.number),
            ),
            const SizedBox(height: 16),
            _Field(label: 'Adresse', controller: _adresseCtrl, maxLines: 2),
            const SizedBox(height: ProfUiSpacing.lg),
            FilledButton.icon(
              onPressed: _saving ? null : () => _save(p),
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Color(0xFFFFFFFF)))
                  : const Icon(Icons.save_outlined, size: 18),
              label: const Text('Enregistrer le profil'),
            ),
          ],
        ),
      ),
    );
  }

  bool _saving = false;

  Future<void> _save(ProfV2Provider p) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final ok = await p.updateProfile({
      'prenom': _prenomCtrl.text.trim(),
      'nom': _nomCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'telephone': _telCtrl.text.trim(),
      'matiere': _matiereCtrl.text.trim(),
      'etablissement': _etablissementCtrl.text.trim(),
      'ville': _villeCtrl.text.trim(),
      'adresse': _adresseCtrl.text.trim(),
      'code_postal': _cpCtrl.text.trim(),
    });
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Profil mis à jour' : (p.error ?? 'Erreur')),
      backgroundColor: ok ? ProfUiColors.success : ProfUiColors.error,
    ));
  }

  static String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;
}

// ── Password Tab ─────────────────────────────────────────────────────────────
class _PasswordTab extends StatefulWidget {
  const _PasswordTab();

  @override
  State<_PasswordTab> createState() => _PasswordTabState();
}

class _PasswordTabState extends State<_PasswordTab> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _saving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.read<ProfV2Provider>();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(ProfUiSpacing.lg),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ProfSectionHeader(title: 'Modifier le mot de passe'),
            const SizedBox(height: ProfUiSpacing.md),
            TextFormField(
              controller: _currentCtrl,
              obscureText: _obscureCurrent,
              decoration: InputDecoration(
                labelText: 'Mot de passe actuel',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(_obscureCurrent
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () =>
                      setState(() => _obscureCurrent = !_obscureCurrent),
                ),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Champ obligatoire' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _newCtrl,
              obscureText: _obscureNew,
              decoration: InputDecoration(
                labelText: 'Nouveau mot de passe',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(_obscureNew
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () =>
                      setState(() => _obscureNew = !_obscureNew),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Champ obligatoire';
                if (v.length < 8) return 'Min. 8 caractères';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmCtrl,
              obscureText: _obscureConfirm,
              decoration: InputDecoration(
                labelText: 'Confirmer le mot de passe',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(_obscureConfirm
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
              validator: (v) {
                if (v != _newCtrl.text) return 'Les mots de passe ne correspondent pas';
                return null;
              },
            ),
            const SizedBox(height: ProfUiSpacing.lg),
            FilledButton.icon(
              onPressed: _saving ? null : () => _save(p),
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Color(0xFFFFFFFF)))
                  : const Icon(Icons.lock_reset_outlined, size: 18),
              label: const Text('Modifier le mot de passe'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save(ProfV2Provider p) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final ok = await p.changePassword(
      currentPassword: _currentCtrl.text,
      newPassword: _newCtrl.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      _currentCtrl.clear();
      _newCtrl.clear();
      _confirmCtrl.clear();
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Mot de passe modifié' : (p.error ?? 'Erreur')),
      backgroundColor: ok ? ProfUiColors.success : ProfUiColors.error,
    ));
  }
}

// ── Language Tab ─────────────────────────────────────────────────────────────
class _LanguageTab extends StatefulWidget {
  const _LanguageTab();

  @override
  State<_LanguageTab> createState() => _LanguageTabState();
}

class _LanguageTabState extends State<_LanguageTab> {
  String _selectedLang = 'fr';

  static const _langs = [
    {'code': 'fr', 'label': 'Français', 'flag': '🇫🇷'},
    {'code': 'ar', 'label': 'العربية', 'flag': '🇩🇿'},
    {'code': 'en', 'label': 'English', 'flag': '🇬🇧'},
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(ProfUiSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ProfSectionHeader(title: 'Langue de l\'interface'),
          const SizedBox(height: ProfUiSpacing.md),
          for (final l in _langs)
            RadioListTile<String>(
              value: '${l['code']}',
              groupValue: _selectedLang,
              title: Text('${l['flag']}  ${l['label']}'),
              activeColor: ProfUiColors.primary,
              onChanged: (v) => setState(() => _selectedLang = v!),
            ),
          const SizedBox(height: ProfUiSpacing.lg),
          FilledButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Langue mise à jour'),
                backgroundColor: ProfUiColors.success,
              ));
            },
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Appliquer'),
          ),
        ],
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.maxLines = 1,
  });
  final String label;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      validator: validator,
    );
  }
}

class _TwoColRow extends StatelessWidget {
  const _TwoColRow({required this.left, required this.right});
  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: left),
        const SizedBox(width: 16),
        Expanded(child: right),
      ],
    );
  }
}
