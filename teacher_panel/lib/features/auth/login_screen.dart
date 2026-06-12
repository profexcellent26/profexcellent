import 'package:flutter/material.dart';
import 'package:profexcellent_teacher/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/state/locale_prefs_controller.dart';
import '../../core/widgets/profexcellent_logo.dart';
import '../../core/theme/app_theme.dart';
import 'auth_controller.dart';
import 'data/auth_repository.dart';
import 'forgot_password_screen.dart';
import 'widgets/auth_screen_background.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  static const _purple = AuthScreenBackground.purpleTop;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _loading = true);
    try {
      await context.read<AuthController>().login(_email.text, _password.text);
      if (!mounted) return;
      context.go('/dashboard');
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      final l = AppLocalizations.of(context);
      setState(() => _error = l?.error_unknown ?? 'Error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _fieldDecoration(BuildContext context, {required String label, Widget? prefix, Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: prefix,
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _purple, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.dangerFg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final langCode = context.watch<LocalePrefsController>().locale.languageCode;
    final w = MediaQuery.sizeOf(context).width;
    final cardW = (w - 48).clamp(0.0, 400.0);

    return Scaffold(
      body: AuthScreenBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: cardW),
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: AutofillGroup(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(child: ProfExcellentLogo(size: 80)),
                          const SizedBox(height: 20),
                          Text(
                            l.app_brand,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: _purple,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l.teacher_space_subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                          ),
                          const SizedBox(height: 24),
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            decoration: _fieldDecoration(
                              context,
                              label: l.login_email,
                              prefix: const Icon(Icons.email_outlined, color: _purple),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return l.val_email_required;
                              if (!v.contains('@')) return l.val_email_invalid;
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _password,
                            obscureText: _obscurePassword,
                            autofillHints: const [AutofillHints.password],
                            decoration: _fieldDecoration(
                              context,
                              label: l.login_password,
                              prefix: const Icon(Icons.lock_outlined, color: _purple),
                              suffix: IconButton(
                                tooltip: _obscurePassword ? 'Show' : 'Hide',
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ),
                            validator: (v) => (v == null || v.isEmpty) ? l.val_password_required : null,
                            onFieldSubmitted: (_) => _submit(),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.dangerBg,
                                borderRadius: AppDecorations.controlRadius,
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline, color: AppColors.dangerFg, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _error!,
                                      style: const TextStyle(color: AppColors.dangerFg, fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 52,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [_purple, AuthScreenBackground.purpleBottom],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Material(
                                type: MaterialType.transparency,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: _loading ? null : _submit,
                                  child: Center(
                                    child: _loading
                                        ? const SizedBox(
                                            height: 22,
                                            width: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Text(
                                            l.login_button,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.center,
                            child: TextButton(
                              onPressed: _loading ? null : () => context.push(ForgotPasswordScreen.path),
                              child: Text(
                                l.login_forgot_password,
                                style: const TextStyle(
                                  color: _purple,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _LangChip(
                                label: 'FR',
                                selected: langCode == 'fr',
                                onTap: () => context
                                    .read<LocalePrefsController>()
                                    .setLocale(const Locale('fr')),
                              ),
                              const SizedBox(width: 10),
                              _LangChip(
                                label: 'EN',
                                selected: langCode == 'en',
                                onTap: () => context
                                    .read<LocalePrefsController>()
                                    .setLocale(const Locale('en')),
                              ),
                              const SizedBox(width: 10),
                              _LangChip(
                                label: 'AR',
                                selected: langCode == 'ar',
                                onTap: () => context
                                    .read<LocalePrefsController>()
                                    .setLocale(const Locale('ar')),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            alignment: WrapAlignment.center,
                            spacing: 0,
                            children: [
                              Text(
                                l.login_register_lead,
                                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                              ),
                              TextButton(
                                onPressed: _loading ? null : () => context.go('/register'),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  l.login_register_action,
                                  style: const TextStyle(
                                    color: _purple,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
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
        ),
      ),
    );
  }
}

class _LangChip extends StatelessWidget {
  const _LangChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AuthScreenBackground.purpleTop : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AuthScreenBackground.purpleTop : Colors.grey.shade400,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : Colors.grey.shade800,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
