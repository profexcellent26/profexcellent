import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/subscription_invoice_model.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/subscription_model.dart';
import 'package:profexcellent/features/shared/subscriptions/providers/subscription_provider.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    final prov = context.read<SubscriptionProvider>();
    final schoolId = auth.user?.schoolId ?? '';
    await Future.wait([
      prov.loadCurrentSubscription(schoolId),
      prov.loadAvailablePlans(),
      prov.loadInvoices(schoolId, refresh: true),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SubscriptionProvider>();
    final sub = prov.currentSubscription;

    return Scaffold(
      appBar: AppBar(
        title: Text('subscription.title'.tr()),
        actions: [
          IconButton(
            icon: const Icon(Icons.support_agent_outlined),
            tooltip: 'subscription.contact_support'.tr(),
            onPressed: () => ProfSnackbar.show(
              context,
              variant: ProfSnackbarVariant.info,
              message: 'subscription.contact_support'.tr(),
            ),
          ),
        ],
      ),
      body: prov.state == SubscriptionUiState.loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (sub != null) ...[
                    _buildCurrentPlanCard(sub),
                    const SizedBox(height: AppSpacing.md),
                    _buildUsageSection(sub),
                    const SizedBox(height: AppSpacing.md),
                    _buildFeaturesGrid(sub),
                    const SizedBox(height: AppSpacing.md),
                  ] else
                    _buildPlaceholder(),
                  if (prov.availablePlans.length > 1) ...[
                    _buildSectionHeader('subscription.upgrade'.tr()),
                    const SizedBox(height: AppSpacing.sm),
                    _buildPlanComparison(prov, sub),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _buildSectionHeader('subscription.invoice.title'.tr()),
                  const SizedBox(height: AppSpacing.sm),
                  _buildInvoiceTable(prov.invoices),
                ],
              ),
            ),
    );
  }

  Widget _buildCurrentPlanCard(SubscriptionModel sub) {
    final fmt = DateFormat('dd/MM/yyyy');
    return ProfCard(
      variant: ProfCardVariant.elevated,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm, vertical: 4),
                decoration: BoxDecoration(
                  color: sub.plan.accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Text(
                  sub.plan.name,
                  style: AppTextStyles.forLocale(
                    context,
                    color: sub.plan.accentColor,
                    size: 16,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _StatusBadge(status: sub.status),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Trial banner
          if (sub.isTrial)
            _AlertBanner(
              color: AppColors.warning,
              icon: Icons.timer_outlined,
              message:
                  '${'subscription.banner.trial'.tr()} — ${sub.daysRemaining} ${'subscription.days_remaining'.tr()}',
              cta: 'subscription.banner.renew_cta'.tr(),
              onTap: () => context.push('/school-admin/subscription/upgrade'),
            ),
          // Expired banner
          if (sub.isExpired)
            _AlertBanner(
              color: AppColors.error,
              icon: Icons.cancel_outlined,
              message: 'subscription.banner.expired'.tr(),
              cta: 'subscription.banner.renew_cta'.tr(),
              onTap: () => context.push('/school-admin/subscription/upgrade'),
            ),
          // Expiring soon
          if (sub.isActive && sub.daysRemaining < 30 && !sub.isExpired)
            _AlertBanner(
              color: sub.daysRemaining < 7
                  ? AppColors.error
                  : AppColors.warning,
              icon: Icons.warning_amber_rounded,
              message:
                  '${'subscription.banner.expiring'.tr()} ${sub.daysRemaining} ${'subscription.days_remaining'.tr()}',
              cta: 'subscription.renew'.tr(),
              onTap: () => context.push('/school-admin/subscription/upgrade'),
            ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${'subscription.expires_on'.tr()}: ${fmt.format(sub.endDate)}',
            style: AppTextStyles.forLocale(
              context,
              color: AppColors.outlineLight,
              size: 13,
              weight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          LinearProgressIndicator(
            value: sub.expiryProgressValue,
            backgroundColor: AppColors.outlineLight,
            valueColor: AlwaysStoppedAnimation(sub.expiryColor),
            borderRadius: BorderRadius.circular(4),
            minHeight: 8,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${sub.daysRemaining} ${'subscription.days_remaining'.tr()}',
            style: AppTextStyles.forLocale(
              context,
              color: sub.expiryColor,
              size: 12,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsageSection(SubscriptionModel sub) {
    return ProfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'subscription.usage.students'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 14,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _UsageBar(
            label: 'subscription.usage.students'.tr(),
            value: sub.studentCount,
            max: sub.plan.maxStudents,
          ),
          _UsageBar(
            label: 'subscription.usage.teachers'.tr(),
            value: sub.teacherCount,
            max: sub.plan.maxTeachers,
          ),
          _UsageBar(
            label: 'subscription.usage.storage'.tr(),
            value: sub.storageUsedMb,
            max: sub.plan.maxStorageGb * 1024,
            unit: 'MB',
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesGrid(SubscriptionModel sub) {
    const allFeatures = [
      ('attendance', 'plans.feature.attendance'),
      ('timetable', 'plans.feature.timetable'),
      ('exams', 'plans.feature.exams'),
      ('report_cards', 'plans.feature.report_cards'),
      ('fees', 'plans.feature.fees'),
      ('hr_payroll', 'plans.feature.hr'),
      ('library', 'plans.feature.library'),
      ('inventory', 'plans.feature.inventory'),
      ('chat', 'plans.feature.chat'),
      ('ai_analytics', 'plans.feature.ai'),
      ('admissions', 'plans.feature.admissions'),
      ('lms_courses', 'plans.feature.lms'),
    ];
    return ProfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'plans.features'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 14,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 4,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            children: allFeatures.map((feat) {
              final included = sub.isTrial || sub.plan.hasFeature(feat.$1);
              return Row(
                children: [
                  Icon(
                    included ? Icons.check_circle : Icons.radio_button_unchecked,
                    size: 16,
                    color: included ? AppColors.success : AppColors.outlineLight,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      feat.$2.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: included
                            ? Theme.of(context).colorScheme.onSurface
                            : AppColors.outlineLight,
                        size: 12,
                        weight: FontWeight.w400,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanComparison(
      SubscriptionProvider prov, SubscriptionModel? sub) {
    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: prov.availablePlans.length,
        separatorBuilder: (_, __) =>
            const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, i) {
          final plan = prov.availablePlans[i];
          final isCurrent = sub?.planId == plan.id;
          return SizedBox(
            width: 160,
            child: ProfCard(
              variant: isCurrent
                  ? ProfCardVariant.elevated
                  : ProfCardVariant.bordered,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isCurrent)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: plan.accentColor.withValues(alpha: 0.15),
                        borderRadius:
                            BorderRadius.circular(AppRadius.small),
                      ),
                      child: Text(
                        'plans.current'.tr(),
                        style: AppTextStyles.forLocale(
                          context,
                          color: plan.accentColor,
                          size: 10,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  Text(
                    plan.name,
                    style: AppTextStyles.forLocale(
                      context,
                      color: Theme.of(context).colorScheme.onSurface,
                      size: 15,
                      weight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${plan.priceMonthly.toStringAsFixed(0)} MAD / mois',
                    style: AppTextStyles.forLocale(
                      context,
                      color: plan.accentColor,
                      size: 13,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (!isCurrent)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => context.push(
                          '/school-admin/subscription/upgrade',
                          extra: plan,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: plan.accentColor,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                        ),
                        child: Text(
                          'plans.choose'.tr(),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInvoiceTable(List<SubscriptionInvoiceModel> invoices) {
    if (invoices.isEmpty) {
      return Center(
        child: Text(
          'subscription.invoice.title'.tr(),
          style: AppTextStyles.forLocale(
            context,
            color: AppColors.outlineLight,
            size: 13,
            weight: FontWeight.w400,
          ),
        ),
      );
    }
    final fmt = DateFormat('dd/MM/yyyy');
    return Column(
      children: invoices.map((inv) {
        return ProfCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inv.invoiceNumber,
                      style: AppTextStyles.forLocale(
                        context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 13,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      fmt.format(inv.periodStart),
                      style: AppTextStyles.forLocale(
                        context,
                        color: AppColors.outlineLight,
                        size: 12,
                        weight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${inv.amount.toStringAsFixed(0)} ${inv.currency}',
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 14,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: inv.statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Text(
                  'subscription.invoice.status.${inv.status}'.tr(),
                  style: AppTextStyles.forLocale(
                    context,
                    color: inv.statusColor,
                    size: 11,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.download_outlined, size: 18),
                tooltip: 'subscription.invoice.download'.tr(),
                onPressed: () {},
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          'subscription.title'.tr(),
          style: AppTextStyles.forLocale(
            context,
            color: AppColors.outlineLight,
            size: 14,
            weight: FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: AppTextStyles.forLocale(
        context,
        color: Theme.of(context).colorScheme.onSurface,
        size: 15,
        weight: FontWeight.w700,
      ),
    );
  }
}

// ── Supporting widgets ─────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;

  Color get _color {
    switch (status) {
      case 'active':
        return AppColors.success;
      case 'trial':
        return AppColors.warning;
      case 'expired':
        return AppColors.error;
      case 'suspended':
        return AppColors.error;
      default:
        return AppColors.outlineLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        'subscription.status.$status'.tr(),
        style: AppTextStyles.forLocale(
          context,
          color: _color,
          size: 12,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.color,
    required this.icon,
    required this.message,
    required this.cta,
    required this.onTap,
  });
  final Color color;
  final IconData icon;
  final String message;
  final String cta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.small),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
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
            onPressed: onTap,
            style: TextButton.styleFrom(
              foregroundColor: color,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(
              cta,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _UsageBar extends StatelessWidget {
  const _UsageBar({
    required this.label,
    required this.value,
    required this.max,
    this.unit = '',
  });
  final String label;
  final int value;
  final int? max;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final ratio = max == null || max == 0 ? 0.0 : (value / max!).clamp(0.0, 1.0);
    final color = ratio > 0.8 ? AppColors.error : AppColors.success;
    final maxLabel = max == null ? '∞' : '$max$unit';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.outlineLight,
                  size: 12,
                  weight: FontWeight.w400,
                ),
              ),
              Text(
                '$value$unit / $maxLabel',
                style: AppTextStyles.forLocale(
                  context,
                  color: color,
                  size: 12,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: ratio,
            backgroundColor: AppColors.outlineLight,
            valueColor: AlwaysStoppedAnimation(color),
            borderRadius: BorderRadius.circular(4),
            minHeight: 6,
          ),
        ],
      ),
    );
  }
}
