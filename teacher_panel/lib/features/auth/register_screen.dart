import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent_teacher/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import 'auth_controller.dart';
import 'data/auth_repository.dart';
import 'widgets/auth_screen_background.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _step = 0;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscurePasswordConfirm = true;
  String? _error;

  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  String? _civilite;
  String? _niveau;
  String? _matiere;

  final _addr = TextEditingController();
  final _ville = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();

  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  bool _terms = false;
  Uint8List? _photoBytes;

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

  static const _purple = AuthScreenBackground.purpleTop;

  @override
  void dispose() {
    _prenom.dispose();
    _nom.dispose();
    _addr.dispose();
    _ville.dispose();
    _email.dispose();
    _phone.dispose();
    _pw.dispose();
    _pw2.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    if (r != null && r.files.isNotEmpty && r.files.single.bytes != null) {
      setState(() => _photoBytes = r.files.single.bytes);
    }
  }

  String? _validateStep(AppLocalizations l, int step) {
    switch (step) {
      case 0:
        if (_photoBytes == null) return l.register_error_photo;
        if (_civilite == null || _civilite!.isEmpty) return l.register_error_fill_step;
        if (_prenom.text.trim().isEmpty) return l.val_first_name_required;
        if (_nom.text.trim().isEmpty) return l.val_last_name_required;
        if (_niveau == null || _niveau!.isEmpty) return l.val_level_required;
        if (_matiere == null || _matiere!.isEmpty) return l.val_subject_required;
        return null;
      case 1:
        if (_addr.text.trim().isEmpty) return l.val_address_required;
        if (_ville.text.trim().isEmpty) return l.val_city_required;
        final email = _email.text.trim();
        if (email.isEmpty) return l.val_email_required;
        if (!email.contains('@')) return l.val_email_invalid;
        if (_phone.text.trim().isEmpty) return l.val_phone_required;
        return null;
      case 2:
        if (_pw.text.length < 8 || _pw.text != _pw2.text) {
          return l.register_error_password;
        }
        if (!_terms) return l.register_error_terms;
        return null;
      default:
        return null;
    }
  }

  void _goNext(AppLocalizations l) {
    final err = _validateStep(l, _step);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _error = null;
      _step++;
    });
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context)!;
    final err = _validateStep(l, 2);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final fullName = '${_prenom.text.trim()} ${_nom.text.trim()}'.trim();
    final name = fullName.isNotEmpty ? fullName : _email.text.trim().split('@').first;
    final email = _email.text.trim();
    final password = _pw.text;
    final profilePayload = {
      'civilite': _civilite,
      'prenom': _prenom.text.trim(),
      'nom': _nom.text.trim(),
      'niveau': _niveau,
      'matiere': _matiere,
      'adresse': _addr.text.trim(),
      'ville': _ville.text.trim(),
      'email': email,
      'telephone': _phone.text.trim(),
      'terms_accepted': true,
    };
    try {
      await context.read<AuthController>().registerAsTeacher(
            name: name,
            email: email,
            password: password,
            profilePayload: profilePayload,
          );
      if (!mounted) return;
      context.go('/dashboard');
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _decoration(String label, {Widget? prefix, Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: prefix,
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _purple, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final w = MediaQuery.sizeOf(context).width;
    final cardW = (w - 48).clamp(0.0, 520.0);

    return Scaffold(
      body: AuthScreenBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: cardW),
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, 10)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back, color: _purple),
                            onPressed: () => context.go('/login'),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(l.register_title, style: AppTextStyles.hero(context).copyWith(color: _purple)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _StepDots(current: _step),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (_step + 1) / 3,
                          minHeight: 6,
                          color: _purple,
                          backgroundColor: AppColors.border,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(_error!, style: const TextStyle(color: AppColors.dangerFg, fontSize: 13)),
                        ),
                      if (_step == 0) _step1(l),
                      if (_step == 1) _step2(l),
                      if (_step == 2) _step3(l),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          if (_step > 0)
                            TextButton(
                              onPressed: _loading ? null : () => setState(() => _step--),
                              child: Text(l.register_btn_back),
                            ),
                          const Spacer(),
                          if (_step < 2)
                            SizedBox(
                              height: 44,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [_purple, AuthScreenBackground.purpleBottom],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: _loading ? null : () => _goNext(l),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 24),
                                      child: Center(
                                        child: Text(
                                          l.register_btn_next,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              height: 44,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [_purple, AuthScreenBackground.purpleBottom],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: _loading ? null : _submit,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 20),
                                      child: Center(
                                        child: _loading
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                              )
                                            : Text(
                                                l.register_btn_submit,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _step1(AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.register_step1_title, style: AppTextStyles.sectionTitle(context)),
        const SizedBox(height: 16),
        Align(
          child: GestureDetector(
            onTap: _pickPhoto,
            child: CircleAvatar(
              radius: 44,
              backgroundColor: AppColors.primarySoft,
              backgroundImage: _photoBytes != null ? MemoryImage(_photoBytes!) : null,
              child: _photoBytes == null ? const Icon(Icons.add_a_photo_outlined, color: AppColors.primary) : null,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(child: Text(l.register_photo_hint, style: AppTextStyles.small(context))),
        const SizedBox(height: 16),
        Text(l.register_civility, style: AppTextStyles.small(context).copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'M.', label: Text(l.register_civility_mr)),
            ButtonSegment(value: 'Mme', label: Text(l.register_civility_mrs)),
          ],
          selected: _civilite != null ? {_civilite!} : <String>{},
          emptySelectionAllowed: true,
          onSelectionChanged: (s) => setState(() => _civilite = s.firstOrNull),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: TextField(controller: _prenom, decoration: _decoration(l.register_first_name))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _nom, decoration: _decoration(l.register_last_name))),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          // ignore: deprecated_member_use
          value: _niveau,
          decoration: _decoration(l.register_level),
          items: [for (final n in _niveaux) DropdownMenuItem(value: n, child: Text(n))],
          onChanged: (v) => setState(() => _niveau = v),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          // ignore: deprecated_member_use
          value: _matiere,
          decoration: _decoration(l.register_subject),
          items: [for (final m in _matieres) DropdownMenuItem(value: m, child: Text(m))],
          onChanged: (v) => setState(() => _matiere = v),
        ),
      ],
    );
  }

  Widget _step2(AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.register_step2_title, style: AppTextStyles.sectionTitle(context)),
        const SizedBox(height: 16),
        TextField(controller: _addr, decoration: _decoration(l.register_address)),
        const SizedBox(height: 12),
        TextField(controller: _ville, decoration: _decoration(l.register_city)),
        const SizedBox(height: 12),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: _decoration(l.login_email, prefix: const Icon(Icons.email_outlined, color: _purple, size: 22)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: _decoration(l.register_phone, prefix: const Icon(Icons.phone_outlined, color: _purple, size: 22)),
        ),
      ],
    );
  }

  Widget _step3(AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.register_step3_title, style: AppTextStyles.sectionTitle(context)),
        const SizedBox(height: 16),
        TextField(
          controller: _pw,
          obscureText: _obscurePassword,
          decoration: _decoration(
            l.register_password,
            prefix: const Icon(Icons.lock_outlined, color: _purple, size: 22),
            suffix: IconButton(
              tooltip: _obscurePassword ? 'Show' : 'Hide',
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(
                _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _pw2,
          obscureText: _obscurePasswordConfirm,
          decoration: _decoration(
            l.register_password_confirm,
            prefix: const Icon(Icons.lock_outlined, color: _purple, size: 22),
            suffix: IconButton(
              tooltip: _obscurePasswordConfirm ? 'Show' : 'Hide',
              onPressed: () => setState(() => _obscurePasswordConfirm = !_obscurePasswordConfirm),
              icon: Icon(
                _obscurePasswordConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        CheckboxListTile(
          value: _terms,
          onChanged: (v) => setState(() => _terms = v ?? false),
          title: Text(l.register_terms),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        final done = i < current;
        final active = i == current;
        final color = done || active ? AuthScreenBackground.purpleTop : Colors.grey.shade300;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: active ? 12 : 10,
            height: active ? 12 : 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              border: Border.all(
                color: active ? AuthScreenBackground.purpleTop : Colors.grey.shade400,
                width: active ? 0 : 1,
              ),
            ),
          ),
        );
      }),
    );
  }
}
