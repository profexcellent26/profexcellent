import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/guards/feature_guard.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/subscriptions/providers/subscription_provider.dart';

/// Wraps a screen to enforce feature-level subscription gating.
/// If the user's current plan does not include [featureKey], the
/// [lockedWidget] (or a default lock screen) is shown instead.
class FeatureGateWidget extends StatelessWidget {
  const FeatureGateWidget({
    super.key,
    required this.featureKey,
    required this.child,
    this.lockedWidget,
  });

  final String featureKey;
  final Widget child;
  final Widget? lockedWidget;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final subProv = context.watch<SubscriptionProvider>();

    final allowed = FeatureGuard.canAccess(
      featureKey,
      subscription: subProv.currentSubscription,
      user: auth.user,
    );

    if (allowed) return child;
    return lockedWidget ?? _DefaultLockedWidget(featureKey: featureKey);
  }
}

class _DefaultLockedWidget extends StatelessWidget {
  const _DefaultLockedWidget({required this.featureKey});
  final String featureKey;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 72,
                color: AppColors.outlineLight,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'feature_gate.locked'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 20,
                  weight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'feature_gate.available_in'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.outlineLight,
                  size: 14,
                  weight: FontWeight.w400,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              ProfButton(
                label: 'feature_gate.upgrade_now'.tr(),
                onPressed: () =>
                    context.push('/school-admin/subscription'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
