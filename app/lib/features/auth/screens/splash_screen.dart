import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/router/app_router.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';

class ProfSplashScreen extends StatefulWidget {
  const ProfSplashScreen({super.key});

  @override
  State<ProfSplashScreen> createState() => _ProfSplashScreenState();
}

class _ProfSplashScreenState extends State<ProfSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppDurations.slow,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _c,
    curve: Curves.easeIn,
  );

  @override
  void initState() {
    super.initState();
    _c.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final auth = context.read<AuthProvider>();
    await auth.checkAuthStatus();
    if (!mounted) return;
    if (auth.status == AuthStatus.authenticated && auth.user != null) {
      context.go(profDashboardPathForRole(auth.user!.role));
    } else {
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.school, size: 88, color: AppColors.primary),
              const SizedBox(height: AppSpacing.md),
              Text(
                'app.name'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 22,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const CircularProgressIndicator(color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
