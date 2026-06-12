import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/plan_model.dart';
import 'package:profexcellent/features/shared/subscriptions/providers/subscription_provider.dart';

class PlanUpgradeScreen extends StatefulWidget {
  const PlanUpgradeScreen({super.key, this.initialPlan});
  final PlanModel? initialPlan;

  @override
  State<PlanUpgradeScreen> createState() => _PlanUpgradeScreenState();
}

class _PlanUpgradeScreenState extends State<PlanUpgradeScreen> {
  late PlanModel? _selectedPlan;
  String _billingPeriod = 'monthly'; // monthly | annual
  String _paymentMethod = 'stripe'; // stripe | paypal | bank
  bool _success = false;

  @override
  void initState() {
    super.initState();
    _selectedPlan = widget.initialPlan;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SubscriptionProvider>().loadAvailablePlans();
    });
  }

  double get _price {
    if (_selectedPlan == null) return 0;
    return _billingPeriod == 'annual'
        ? _selectedPlan!.priceYearly
        : _selectedPlan!.priceMonthly;
  }

  String get _renewalLabel {
    final months = _billingPeriod == 'annual' ? 12 : 1;
    final next = DateTime.now().add(Duration(days: months * 30));
    return DateFormat('dd/MM/yyyy').format(next);
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SubscriptionProvider>();

    if (_success) return _buildSuccess();

    if (_selectedPlan == null && prov.availablePlans.isNotEmpty) {
      _selectedPlan = prov.availablePlans.first;
    }

    return Scaffold(
      appBar: AppBar(title: Text('subscription.upgrade'.tr())),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Plan selector
            if (prov.availablePlans.isNotEmpty) ...[
              Text(
                'plans.title'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 15,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                height: 80,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: prov.availablePlans.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (_, i) {
                    final plan = prov.availablePlans[i];
                    final selected = _selectedPlan?.id == plan.id;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedPlan = plan),
                      child: Container(
                        width: 110,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: selected
                              ? plan.accentColor.withValues(alpha: 0.12)
                              : Theme.of(context).colorScheme.surface,
                          borderRadius:
                              BorderRadius.circular(AppRadius.small),
                          border: Border.all(
                            color: selected
                                ? plan.accentColor
                                : AppColors.outlineLight,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              plan.name,
                              style: AppTextStyles.forLocale(
                                context,
                                color: selected
                                    ? plan.accentColor
                                    : Theme.of(context).colorScheme.onSurface,
                                size: 14,
                                weight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${plan.priceMonthly.toStringAsFixed(0)} MAD/m',
                              style: AppTextStyles.forLocale(
                                context,
                                color: AppColors.outlineLight,
                                size: 11,
                                weight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // Billing toggle
            Text(
              'subscription.billing.monthly'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 15,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _BillingOption(
                    label: 'subscription.billing.monthly'.tr(),
                    selected: _billingPeriod == 'monthly',
                    onTap: () => setState(() => _billingPeriod = 'monthly'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _BillingOption(
                        label: 'subscription.billing.annual'.tr(),
                        selected: _billingPeriod == 'annual',
                        onTap: () => setState(() => _billingPeriod = 'annual'),
                      ),
                      Positioned(
                        top: -8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.success,
                            borderRadius:
                                BorderRadius.circular(AppRadius.small),
                          ),
                          child: Text(
                            'subscription.billing.annual_discount'.tr(),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),

            // Price
            Center(
              child: Column(
                children: [
                  Text(
                    '${_price.toStringAsFixed(0)} MAD',
                    style: AppTextStyles.forLocale(
                      context,
                      color: _selectedPlan?.accentColor ??
                          AppColors.primary,
                      size: 36,
                      weight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    _billingPeriod == 'annual'
                        ? '/ ${'subscription.billing.annual'.tr()}'
                        : '/ ${'subscription.billing.monthly'.tr()}',
                    style: AppTextStyles.forLocale(
                      context,
                      color: AppColors.outlineLight,
                      size: 14,
                      weight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Payment method
            Text(
              'subscription.payment.card'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 15,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                _PaymentButton(
                  icon: Icons.credit_card,
                  label: 'subscription.payment.card'.tr(),
                  selected: _paymentMethod == 'stripe',
                  onTap: () => setState(() => _paymentMethod = 'stripe'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _PaymentButton(
                  icon: Icons.account_balance_outlined,
                  label: 'subscription.payment.bank'.tr(),
                  selected: _paymentMethod == 'bank',
                  onTap: () => setState(() => _paymentMethod = 'bank'),
                ),
              ],
            ),

            if (_paymentMethod == 'stripe') ...[
              const SizedBox(height: AppSpacing.md),
              _buildCardInput(),
            ],

            const SizedBox(height: AppSpacing.md),

            // Order summary
            ProfCard(
              variant: ProfCardVariant.elevated,
              child: Column(
                children: [
                  _SummaryRow(
                    label: 'plans.title'.tr(),
                    value: _selectedPlan?.name ?? '—',
                  ),
                  _SummaryRow(
                    label: 'subscription.billing.monthly'.tr(),
                    value: _billingPeriod == 'annual'
                        ? 'subscription.billing.annual'.tr()
                        : 'subscription.billing.monthly'.tr(),
                  ),
                  _SummaryRow(
                    label: 'subscription.invoice.title'.tr(),
                    value: '${_price.toStringAsFixed(0)} MAD',
                    bold: true,
                  ),
                  _SummaryRow(
                    label: 'subscription.expires_on'.tr(),
                    value: _renewalLabel,
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.sm),

            // Security badges
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outlined, size: 14, color: AppColors.outlineLight),
                const SizedBox(width: 4),
                Text(
                  'SSL',
                  style: AppTextStyles.forLocale(
                    context,
                    color: AppColors.outlineLight,
                    size: 11,
                    weight: FontWeight.w400,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Icon(Icons.verified_outlined, size: 14, color: AppColors.outlineLight),
                const SizedBox(width: 4),
                Text(
                  'Stripe Secured',
                  style: AppTextStyles.forLocale(
                    context,
                    color: AppColors.outlineLight,
                    size: 11,
                    weight: FontWeight.w400,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.lg),

            SizedBox(
              width: double.infinity,
              child: ProfButton(
                onPressed: prov.isUpgrading || _selectedPlan == null
                    ? null
                    : () => _confirm(prov),
                isLoading: prov.isUpgrading,
                label: 'subscription.confirm'.tr(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardInput() {
    return ProfCard(
      child: Column(
        children: [
          TextField(
            decoration: InputDecoration(
              labelText: 'XXXX XXXX XXXX XXXX',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.credit_card),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'MM/YY',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'CVV',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  obscureText: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSuccess() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: AppColors.success, size: 80),
            const SizedBox(height: AppSpacing.md),
            Text(
              'subscription.success.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 22,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'subscription.success.message'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: AppColors.outlineLight,
                size: 14,
                weight: FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            ProfButton(
              label: 'nav.dashboard'.tr(),
              onPressed: () => context.go('/school-admin/dashboard'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm(SubscriptionProvider prov) async {
    final ok = await prov.upgradePlan(
      planId: _selectedPlan!.id,
      billingPeriod: _billingPeriod,
      paymentMethod: _paymentMethod,
    );
    if (!mounted) return;
    if (ok) {
      setState(() => _success = true);
    } else {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.error ?? 'app.error.generic').tr(),
      );
    }
  }
}

class _BillingOption extends StatelessWidget {
  const _BillingOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.1)
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.small),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.outlineLight,
            width: selected ? 2 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTextStyles.forLocale(
            context,
            color: selected
                ? AppColors.primary
                : Theme.of(context).colorScheme.onSurface,
            size: 13,
            weight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _PaymentButton extends StatelessWidget {
  const _PaymentButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.1)
                : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.small),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.outlineLight,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon,
                  color: selected
                      ? AppColors.primary
                      : AppColors.outlineLight),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTextStyles.forLocale(
                  context,
                  color: selected
                      ? AppColors.primary
                      : AppColors.outlineLight,
                  size: 11,
                  weight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTextStyles.forLocale(
              context,
              color: AppColors.outlineLight,
              size: 13,
              weight: FontWeight.w400,
            ),
          ),
          Text(
            value,
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 13,
              weight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
