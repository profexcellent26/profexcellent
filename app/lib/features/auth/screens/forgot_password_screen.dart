import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/auth/data/repositories/auth_repository.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';

class ProfForgotPasswordScreen extends StatefulWidget {
  const ProfForgotPasswordScreen({super.key});

  static const path = '/forgot-password';

  @override
  State<ProfForgotPasswordScreen> createState() =>
      _ProfForgotPasswordScreenState();
}

class _ProfForgotPasswordScreenState extends State<ProfForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();
  final _passFormKey = GlobalKey<FormState>();

  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();

  int _step = 0;
  bool _loading = false;
  String? _errorKey;
  bool _done = false;

  static final _emailRx = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _email.dispose();
    _otp.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  String? _validateEmail(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) {
      return 'auth.email_required'.tr();
    }
    if (!_emailRx.hasMatch(t)) {
      return 'auth.invalid_email'.tr();
    }
    return null;
  }

  String? _validateOtp(String? v) {
    final t = (v ?? '').trim().replaceAll(RegExp(r'\s'), '');
    if (t.isEmpty) {
      return 'auth.otp_required'.tr();
    }
    if (!RegExp(r'^\d{6}$').hasMatch(t)) {
      return 'auth.otp_invalid_length'.tr();
    }
    return null;
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) {
      return 'auth.password_min'.tr();
    }
    if (v.length < 8) {
      return 'auth.password_min'.tr();
    }
    return null;
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _loading = true;
      _errorKey = null;
    });
    try {
      await action();
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _errorKey = e.message);
      }
    } on SocketException catch (_) {
      if (mounted) {
        setState(() => _errorKey = 'app.error.network');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorKey = 'app.error.server');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _sendEmail() async {
    if (!(_emailFormKey.currentState?.validate() ?? false)) {
      return;
    }
    await _run(() async {
      await context.read<AuthProvider>().requestPasswordReset(
            _email.text.trim(),
          );
      if (!mounted) return;
      setState(() => _step = 1);
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'auth.code_sent_hint'.tr(),
      );
    });
  }

  Future<void> _resendCode() async {
    if (_email.text.trim().isEmpty) {
      setState(() => _errorKey = 'auth.email_required');
      return;
    }
    if (_validateEmail(_email.text) != null) {
      setState(() => _errorKey = 'auth.invalid_email');
      return;
    }
    await _run(() async {
      await context.read<AuthProvider>().requestPasswordReset(
            _email.text.trim(),
          );
      if (!mounted) return;
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.info,
        message: 'auth.code_sent_hint'.tr(),
      );
    });
  }

  Future<void> _verifyOtp() async {
    if (!(_otpFormKey.currentState?.validate() ?? false)) {
      return;
    }
    await _run(() async {
      await context.read<AuthProvider>().verifyPasswordResetOtp(
            _email.text.trim(),
            _otp.text.trim(),
          );
      if (!mounted) return;
      setState(() => _step = 2);
    });
  }

  Future<void> _reset() async {
    if (!(_passFormKey.currentState?.validate() ?? false)) {
      return;
    }
    if (_pass.text != _pass2.text) {
      setState(() => _errorKey = 'auth.password_mismatch');
      return;
    }
    await _run(() async {
      await context.read<AuthProvider>().completePasswordResetWithOtp(
            _email.text.trim(),
            _otp.text.trim(),
            _pass.text,
          );
      if (!mounted) return;
      setState(() => _done = true);
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'auth.reset_success'.tr(),
      );
    });
  }

  String _stepSubtitle() {
    switch (_step) {
      case 0:
        return 'auth.recovery_subtitle'.tr();
      case 1:
        return 'auth.recovery_step_otp'.tr();
      case 2:
        return 'auth.recovery_step_password'.tr();
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: CustomScrollView(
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
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: _loading ? null : () => context.pop(),
                    tooltip: 'app.back'.tr(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'auth.recovery_title'.tr(),
                    textAlign: TextAlign.start,
                    style: AppTextStyles.forLocale(
                      context,
                      color: Colors.white,
                      size: 26,
                      weight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'auth.forgot_password'.tr(),
                    textAlign: TextAlign.start,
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
              child: _done
                  ? _SuccessPanel(
                      onBackToLogin: () => context.go('/login'),
                    )
                  : ProfCard(
                      variant: ProfCardVariant.standard,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _stepSubtitle(),
                            textAlign: TextAlign.start,
                            style: AppTextStyles.forLocale(
                              context,
                              color: scheme.onSurface.withValues(alpha: 0.75),
                              size: 14,
                              weight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          if (_step == 0)
                            Form(
                              key: _emailFormKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ProfTextField(
                                    controller: _email,
                                    label: 'auth.email'.tr(),
                                    hint: 'auth.email'.tr(),
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.done,
                                    validator: _validateEmail,
                                    enabled: !_loading,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  ProfButton(
                                    label: 'auth.send_code'.tr(),
                                    fullWidth: true,
                                    isLoading: _loading,
                                    onPressed:
                                        _loading ? null : () => _sendEmail(),
                                  ),
                                ],
                              ),
                            ),
                          if (_step == 1)
                            Form(
                              key: _otpFormKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ProfTextField(
                                    controller: _otp,
                                    label: 'auth.otp_label'.tr(),
                                    hint: 'auth.otp_label'.tr(),
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.done,
                                    validator: _validateOtp,
                                    enabled: !_loading,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  ProfButton(
                                    label: 'app.confirm'.tr(),
                                    fullWidth: true,
                                    isLoading: _loading,
                                    onPressed:
                                        _loading ? null : () => _verifyOtp(),
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: ProfButton(
                                      label: 'auth.resend_code'.tr(),
                                      variant: ProfButtonVariant.text,
                                      fullWidth: false,
                                      isLoading: _loading,
                                      onPressed:
                                          _loading ? null : () => _resendCode(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (_step == 2)
                            Form(
                              key: _passFormKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ProfTextField(
                                    controller: _pass,
                                    label: 'auth.new_password'.tr(),
                                    variant: ProfTextFieldVariant.password,
                                    textInputAction: TextInputAction.next,
                                    validator: _validatePassword,
                                    enabled: !_loading,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  ProfTextField(
                                    controller: _pass2,
                                    label: 'auth.confirm_password'.tr(),
                                    variant: ProfTextFieldVariant.password,
                                    textInputAction: TextInputAction.done,
                                    validator: _validatePassword,
                                    enabled: !_loading,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  ProfButton(
                                    label: 'app.save'.tr(),
                                    fullWidth: true,
                                    isLoading: _loading,
                                    onPressed: _loading ? null : () => _reset(),
                                  ),
                                ],
                              ),
                            ),
                          if (_errorKey != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              _errorKey!.tr(),
                              textAlign: TextAlign.start,
                              style: AppTextStyles.forLocale(
                                context,
                                color: AppColors.error,
                                size: 13,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessPanel extends StatelessWidget {
  const _SuccessPanel({required this.onBackToLogin});

  final VoidCallback onBackToLogin;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ProfCard(
      variant: ProfCardVariant.standard,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: AppDurations.normal,
        builder: (context, v, child) {
          return Opacity(
            opacity: v,
            child: Transform.scale(
              scale: 0.9 + 0.1 * v,
              child: child,
            ),
          );
        },
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.lg),
            Icon(Icons.check_circle, color: AppColors.success, size: 72),
            const SizedBox(height: AppSpacing.md),
            Text(
              'auth.reset_success'.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface,
                size: 18,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'auth.reset_success_subtitle'.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface.withValues(alpha: 0.65),
                size: 13,
                weight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            ProfButton(
              label: 'auth.back_to_login'.tr(),
              fullWidth: true,
              onPressed: onBackToLogin,
            ),
          ],
        ),
      ),
    );
  }
}
