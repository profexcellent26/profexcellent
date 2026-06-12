import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/router/app_router.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/auth/screens/forgot_password_screen.dart';

/// Seuil largeur (px) pour afficher la page en deux colonnes (style SaaS desktop).
const double _kLoginSplitBreakpoint = 880;

/// Fond marketing gauche (proche EduSchool Connect).
const Color _kLoginHeroBg = Color(0xFF1E3A8A);

class ProfLoginScreen extends StatefulWidget {
  const ProfLoginScreen({super.key});

  @override
  State<ProfLoginScreen> createState() => _ProfLoginScreenState();
}

class _ProfLoginScreenState extends State<ProfLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _rememberMe = false;

  Future<void> _loadRemembered() async {
    final p = await SharedPreferences.getInstance();
    final remember = p.getBool('prof_login_remember') ?? false;
    final email = p.getString('prof_login_email') ?? '';
    if (!mounted) return;
    setState(() {
      _rememberMe = remember;
      if (remember && email.isNotEmpty) {
        _email.text = email;
      }
    });
  }

  Future<void> _saveRememberPreference() async {
    final p = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await p.setBool('prof_login_remember', true);
      await p.setString('prof_login_email', _email.text.trim());
    } else {
      await p.setBool('prof_login_remember', false);
      await p.remove('prof_login_email');
    }
  }

  @override
  void initState() {
    super.initState();
    _loadRemembered();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _onEmailLogin(AuthProvider auth) async {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthProvider>().clearError();
    await context.read<AuthProvider>().login(
          _email.text.trim(),
          _password.text,
        );
    if (!context.mounted) return;
    final a = context.read<AuthProvider>();
    if (a.status == AuthStatus.authenticated && a.user != null) {
      await _saveRememberPreference();
      try {
        await FirebaseMessaging.instance.deleteToken();
      } catch (_) {}
      if (context.mounted) {
        context.go(profDashboardPathForRole(a.user!.role));
      }
    }
  }

  Widget _buildHeroSide(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: _kLoginHeroBg),
        CustomPaint(
          painter: _LoginPlusPatternPainter(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 48,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 108,
                          height: 108,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/logo/profexcellent_official.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'app.name'.tr(),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.forLocale(
                            context,
                            color: Colors.white,
                            size: 26,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'auth.hero_headline'.tr(),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.forLocale(
                            context,
                            color: Colors.white,
                            size: 22,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'auth.hero_body'.tr(),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.forLocale(
                            context,
                            color: Colors.white.withValues(alpha: 0.88),
                            size: 14,
                            weight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCopyright(BuildContext context) {
    final year = '${DateTime.now().year}';
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Text(
        'auth.copyright'.tr(
          namedArgs: {'year': year, 'app': 'app.name'.tr()},
        ),
        textAlign: TextAlign.center,
        style: AppTextStyles.forLocale(
          context,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
          size: 12,
          weight: FontWeight.w400,
        ),
      ),
    );
  }

  Widget _buildFormContent({
    required BuildContext context,
    required AuthProvider auth,
    required ColorScheme scheme,
    required bool splitLayout,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'auth.login_title'.tr(),
          style: AppTextStyles.forLocale(
            context,
            color: scheme.onSurface,
            size: splitLayout ? 28 : 22,
            weight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          splitLayout
              ? 'auth.login_split_subtitle'.tr()
              : 'auth.login_subtitle'.tr(),
          style: AppTextStyles.forLocale(
            context,
            color: scheme.onSurface.withValues(alpha: 0.65),
            size: 14,
            weight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ProfTextField(
          controller: _email,
          label: 'auth.email'.tr(),
          hint: splitLayout ? 'auth.email_placeholder'.tr() : 'auth.email'.tr(),
          keyboardType: TextInputType.emailAddress,
          prefix: Icon(
            Icons.mail_outline_rounded,
            color: scheme.onSurface.withValues(alpha: 0.5),
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) {
              return 'app.error.generic'.tr();
            }
            return null;
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ProfTextField(
          controller: _password,
          label: 'auth.password'.tr(),
          variant: ProfTextFieldVariant.password,
          prefix: Icon(
            Icons.lock_outline_rounded,
            color: scheme.onSurface.withValues(alpha: 0.5),
          ),
          validator: (v) {
            if (v == null || v.isEmpty) {
              return 'app.error.generic'.tr();
            }
            return null;
          },
        ),
        if (splitLayout) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                height: 48,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _rememberMe,
                      onChanged: (v) =>
                          setState(() => _rememberMe = v ?? false),
                    ),
                    GestureDetector(
                      onTap: () =>
                          setState(() => _rememberMe = !_rememberMe),
                      child: Text(
                        'auth.remember_me'.tr(),
                        style: AppTextStyles.forLocale(
                          context,
                          color: scheme.onSurface.withValues(alpha: 0.85),
                          size: 14,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () =>
                    context.push(ProfForgotPasswordScreen.path),
                child: Text('auth.forgot_password'.tr()),
              ),
            ],
          ),
        ] else ...[
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Checkbox(
                value: _rememberMe,
                onChanged: (v) => setState(() => _rememberMe = v ?? false),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _rememberMe = !_rememberMe),
                  child: Text(
                    'auth.remember_me'.tr(),
                    style: AppTextStyles.forLocale(
                      context,
                      color: scheme.onSurface.withValues(alpha: 0.85),
                      size: 14,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => context.push(ProfForgotPasswordScreen.path),
              child: Text('auth.forgot_password'.tr()),
            ),
          ),
        ],
        if (auth.errorMessageKey != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            auth.errorMessageKey!.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: AppColors.error,
              size: 13,
              weight: FontWeight.w500,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        ProfButton(
          label: 'auth.sign_in'.tr(),
          fullWidth: true,
          isLoading: auth.status == AuthStatus.loading,
          onPressed: auth.status == AuthStatus.loading
              ? null
              : () => _onEmailLogin(auth),
        ),
        _buildCopyright(context),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final split = width >= _kLoginSplitBreakpoint;

    if (split) {
      return Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _buildHeroSide(context)),
            Expanded(
              child: ColoredBox(
                color: scheme.surface,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      vertical: 32,
                      horizontal: 32,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Form(
                        key: _formKey,
                        child: _buildFormContent(
                          context: context,
                          auth: auth,
                          scheme: scheme,
                          splitLayout: true,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xxxl,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Image.asset(
                        'assets/logo/profexcellent_official.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'app.name'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: Colors.white,
                        size: 28,
                        weight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'auth.tagline'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: Colors.white70,
                        size: 14,
                        weight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: SliverToBoxAdapter(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: ProfCard(
                      variant: ProfCardVariant.standard,
                      child: Form(
                        key: _formKey,
                        child: _buildFormContent(
                          context: context,
                          auth: auth,
                          scheme: scheme,
                          splitLayout: false,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginPlusPatternPainter extends CustomPainter {
  _LoginPlusPatternPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    const step = 28.0;
    const arm = 5.0;
    for (var x = 0.0; x < size.width + step; x += step) {
      for (var y = 0.0; y < size.height + step; y += step) {
        canvas.drawLine(Offset(x, y - arm), Offset(x, y + arm), paint);
        canvas.drawLine(Offset(x - arm, y), Offset(x + arm, y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LoginPlusPatternPainter oldDelegate) =>
      oldDelegate.color != color;
}
