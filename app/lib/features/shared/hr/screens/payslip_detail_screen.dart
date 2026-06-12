import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/hr/data/models/payslip_model.dart';
import 'package:profexcellent/features/shared/hr/services/payslip_pdf_service.dart';

class PayslipDetailScreen extends StatelessWidget {
  const PayslipDetailScreen({super.key, required this.payslip});
  final PayslipModel payslip;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${payslip.monthYear} — ${payslip.employeeName}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'hr.payslip.download'.tr(),
            onPressed: () => _download(context),
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'hr.payslip.share'.tr(),
            onPressed: () => _share(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Employee info
          _SectionCard(
            children: [
              _Row('app.name'.tr(), payslip.employeeName),
              _Row('hr.staff.employee_id'.tr(), payslip.employeeIdCode),
              if (payslip.jobTitle != null)
                _Row('hr.staff.job_title'.tr(), payslip.jobTitle!),
              if (payslip.department != null)
                _Row(
                  'hr.staff.department.administration'.tr(),
                  payslip.department!,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Attendance
          _SectionCard(
            label: 'app.attendance'.tr(),
            children: [
              _Row('hr.payslip.working_days'.tr(),
                  '${payslip.workingDays}'),
              _Row('hr.payslip.present_days'.tr(),
                  '${payslip.presentDays}'),
              _Row('hr.payslip.absent_days'.tr(),
                  '${payslip.absentDays}'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Earnings
          if (payslip.earnings.isNotEmpty)
            _ComponentTable(
              title: 'hr.payslip.earnings'.tr(),
              color: AppColors.success,
              components: payslip.earnings,
            ),
          const SizedBox(height: AppSpacing.md),
          // Deductions
          if (payslip.deductions.isNotEmpty)
            _ComponentTable(
              title: 'hr.payslip.deductions'.tr(),
              color: AppColors.error,
              components: payslip.deductions,
            ),
          const SizedBox(height: AppSpacing.lg),
          // Net salary
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary,
                  AppColors.primary.withValues(alpha: 0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(AppRadius.large),
            ),
            child: Column(
              children: [
                Text(
                  'hr.payslip.net_salary'.tr(),
                  style: AppTextStyles.forLocale(
                    context,
                    color: Colors.white70,
                    size: 14,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${payslip.netSalary.toStringAsFixed(2)} MAD',
                  style: AppTextStyles.forLocale(
                    context,
                    color: Colors.white,
                    size: 32,
                    weight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Future<void> _download(BuildContext context) async {
    try {
      await PayslipPdfService.generatePayslipPdf(
        payslip: payslip,
      );
      if (!context.mounted) return;
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'hr.payslip.download'.tr(),
      );
    } catch (e) {
      if (!context.mounted) return;
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: 'app.error.generic'.tr(),
      );
    }
  }

  Future<void> _share(BuildContext context) async {
    try {
      await PayslipPdfService.generatePayslipPdf(payslip: payslip);
      if (!context.mounted) return;
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.info,
        message: 'hr.payslip.share'.tr(),
      );
    } catch (e) {
      if (!context.mounted) return;
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: 'app.error.generic'.tr(),
      );
    }
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children, this.label});
  final List<Widget> children;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label != null) ...[
              Text(
                label!,
                style: AppTextStyles.forLocale(
                  context,
                  size: 13,
                  weight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const Divider(),
            ],
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
                size: 13,
                  weight: FontWeight.w400),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: AppTextStyles.forLocale(
                context,
                size: 13,
                weight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComponentTable extends StatelessWidget {
  const _ComponentTable({
    required this.title,
    required this.color,
    required this.components,
  });
  final String title;
  final Color color;
  final List<PayslipComponentLine> components;

  @override
  Widget build(BuildContext context) {
    final total = components.fold<double>(
        0, (sum, c) => sum + c.amount);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.small)),
            ),
            child: Text(
              title,
              style: AppTextStyles.forLocale(
                context,
                color: color,
                size: 13,
                weight: FontWeight.w800,
              ),
            ),
          ),
          ...components.map(
            (c) => Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(child: Text(c.name)),
                  Text(
                    '${c.amount.toStringAsFixed(2)} MAD',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: color),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                    child: Text(
                  'app.total'.tr(),
                  style:
                      const TextStyle(fontWeight: FontWeight.w800),
                )),
                Text(
                  '${total.toStringAsFixed(2)} MAD',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: color,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
