import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/shared/subscriptions/providers/subscription_provider.dart';

/// Displays a dismissible subscription status banner at the top of the
/// school admin dashboard.  Shows nothing when subscription is healthy
/// (active + > 30 days remaining).
class SubscriptionBannerWidget extends StatelessWidget {
  const SubscriptionBannerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SubscriptionProvider>();
    final sub = prov.currentSubscription;

    if (sub == null) return const SizedBox.shrink();
    if (sub.isActive && sub.daysRemaining > 30) return const SizedBox.shrink();

    final (Color color, IconData icon, String message) = switch (true) {
      _ when sub.isExpired => (
          AppColors.error,
          Icons.cancel_outlined,
          'subscription.banner.expired'.tr(),
        ),
      _ when sub.isSuspended => (
          AppColors.error,
          Icons.block_outlined,
          'subscription.status.suspended'.tr(),
        ),
      _ when sub.isTrial => (
          AppColors.warning,
          Icons.timer_outlined,
          '${'subscription.banner.trial'.tr()} — ${sub.daysRemaining} ${'subscription.days_remaining'.tr()}',
        ),
      _ when sub.daysRemaining < 7 => (
          AppColors.error,
          Icons.warning_rounded,
          '${'subscription.banner.expiring'.tr()} ${sub.daysRemaining} ${'subscription.days_remaining'.tr()}!',
        ),
      _ => (
          AppColors.warning,
          Icons.warning_amber_rounded,
          '${'subscription.banner.expiring'.tr()} ${sub.daysRemaining} ${'subscription.days_remaining'.tr()}',
        ),
    };

    return Container(
      margin: const EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.sm,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.forLocale(
                context,
                color: color,
                size: 12,
                weight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: () =>
                context.push('/school-admin/subscription'),
            style: TextButton.styleFrom(
              foregroundColor: color,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'subscription.banner.renew_cta'.tr(),
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color),
            ),
          ),
        ],
      ),
    );
  }
}
