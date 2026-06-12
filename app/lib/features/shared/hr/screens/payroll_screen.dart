import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/hr/data/models/payroll_run_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/payslip_model.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';

class PayrollScreen extends StatefulWidget {
  const PayrollScreen({super.key});

  @override
  State<PayrollScreen> createState() => _PayrollScreenState();
}

class _PayrollScreenState extends State<PayrollScreen> {
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HrProvider>().loadPayrollRuns();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<HrProvider>();
    final loading = prov.state == HrUiState.loading;

    return Scaffold(
      appBar: AppBar(
        title: Text('hr.payroll.title'.tr()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Month/year selector
          _MonthYearPicker(
            month: _selectedMonth,
            year: _selectedYear,
            onChange: (m, y) =>
                setState(() { _selectedMonth = m; _selectedYear = y; }),
          ),
          const SizedBox(height: AppSpacing.md),
          // Run payroll button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.play_circle_outline),
            label: Text('hr.payroll.run'.tr()),
            onPressed: loading ? null : () => _confirmRun(context, prov),
          ),
          const SizedBox(height: AppSpacing.lg),
          // Current run detail or list
          if (prov.currentPayrollRun != null) ...[
            _PayrollRunCard(
              run: prov.currentPayrollRun!,
              onApprove: prov.currentPayrollRun!.status == 'draft'
                  ? () => _approvePayroll(context, prov)
                  : null,
              onSend: prov.currentPayrollRun!.status == 'approved'
                  ? () => _confirmSend(context, prov)
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            if (prov.payslips.isNotEmpty) ...[
              Text(
                'hr.payslip.title'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 14,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...prov.payslips.map((ps) => Padding(
                    padding:
                        const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: _PayslipRow(
                      payslip: ps,
                      onDownload: () async {
                        await prov.downloadPayslip(ps.id);
                        if (!context.mounted) return;
                        ProfSnackbar.show(
                          context,
                          variant: ProfSnackbarVariant.info,
                          message: 'hr.payslip.download'.tr(),
                        );
                      },
                    ),
                  )),
            ],
          ] else if (prov.state == HrUiState.empty ||
              prov.payrollRuns.isEmpty) ...[
            ProfEmptyState(
              icon: Icons.payments_outlined,
              title: 'hr.payroll.empty.title'.tr(),
              subtitle: 'hr.payroll.empty.subtitle'.tr(),
            ),
          ] else ...[
            Text(
              'hr.payroll.history'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 14,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...prov.payrollRuns
                .map((r) => Padding(
                      padding:
                          const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _PayrollHistoryCard(
                        run: r,
                        onTap: () {
                          prov.loadPayrollRunDetail(r.id);
                        },
                      ),
                    ))
                .toList(),
          ],
        ],
      ),
    );
  }

  void _confirmRun(BuildContext ctx, HrProvider prov) {
    ProfDialog.show(
      ctx,
      variant: ProfDialogVariant.info,
      title: 'hr.payroll.run'.tr(),
      message: '${'hr.payroll.run_preview'.tr()}\n'
          '${_MonthYearPicker._months[_selectedMonth - 1]} $_selectedYear',
      confirmLabel: 'app.confirm'.tr(),
      cancelLabel: 'app.cancel'.tr(),
      onConfirm: () async {
        final run = await prov.runPayroll(_selectedMonth, _selectedYear);
        if (!mounted) return;
        if (run != null) {
          prov.loadPayrollRunDetail(run.id);
          ProfSnackbar.show(
            context,
            variant: ProfSnackbarVariant.success,
            message: 'hr.payroll.run_success'.tr(),
          );
        } else {
          ProfSnackbar.show(
            context,
            variant: ProfSnackbarVariant.error,
            message: (prov.errorKey ?? 'app.error.generic').tr(),
          );
        }
      },
    );
  }

  Future<void> _approvePayroll(
      BuildContext ctx, HrProvider prov) async {
    await prov.approvePayroll(prov.currentPayrollRun!.id);
    if (!mounted) return;
    if (prov.state == HrUiState.error) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.errorKey ?? 'app.error.generic').tr(),
      );
    } else {
              ProfSnackbar.show(
                context,
                variant: ProfSnackbarVariant.success,
                message: 'hr.payroll.approve_success'.tr(),
              );
    }
  }

  void _confirmSend(BuildContext ctx, HrProvider prov) {
    final count = prov.payslips.length;
    ProfDialog.show(
      ctx,
      variant: ProfDialogVariant.warning,
      title: 'hr.payroll.send_all'.tr(),
      message: '$count ${'hr.payroll.send_all_confirm'.tr()}',
      confirmLabel: 'hr.payroll.send_all'.tr(),
      cancelLabel: 'app.cancel'.tr(),
      onConfirm: () async {
        await prov.sendPayslips(prov.currentPayrollRun!.id);
        if (!mounted) return;
        if (prov.state != HrUiState.error) {
          ProfSnackbar.show(
            context,
            variant: ProfSnackbarVariant.success,
            message: 'hr.payroll.sent_success'.tr(),
          );
        }
      },
    );
  }
}

class _MonthYearPicker extends StatelessWidget {
  const _MonthYearPicker({
    required this.month,
    required this.year,
    required this.onChange,
  });
  final int month;
  final int year;
  final void Function(int m, int y) onChange;

  static const _months = [
    'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun',
    'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc',
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () {
            final prev = month == 1
                ? (12, year - 1)
                : (month - 1, year);
            onChange(prev.$1, prev.$2);
          },
        ),
        Expanded(
          child: Center(
            child: Text(
              '${_months[month - 1]} $year',
              style: AppTextStyles.forLocale(
                context,
                size: 18,
                weight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () {
            final next = month == 12
                ? (1, year + 1)
                : (month + 1, year);
            onChange(next.$1, next.$2);
          },
        ),
      ],
    );
  }
}

class _PayrollRunCard extends StatelessWidget {
  const _PayrollRunCard({
    required this.run,
    this.onApprove,
    this.onSend,
  });
  final PayrollRunModel run;
  final VoidCallback? onApprove;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final (statusColor, statusBg) = switch (run.status) {
      'approved' => (Colors.blue.shade700, Colors.blue.shade50),
      'paid' => (Colors.green.shade700, Colors.green.shade50),
      _ => (Colors.orange.shade700, Colors.orange.shade50),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  run.monthYear,
                  style: AppTextStyles.forLocale(
                    context,
                    size: 18,
                    weight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius:
                        BorderRadius.circular(AppRadius.small),
                  ),
                  child: Text(
                    'hr.payroll.status.${run.status}'.tr(),
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusColor),
                  ),
                ),
              ],
            ),
            const Divider(height: AppSpacing.lg),
            Row(
              children: [
                _PayStat(
                    label: 'hr.payroll.total_gross'.tr(),
                    value:
                        '${run.totalGross.toStringAsFixed(0)} MAD',
                    color: AppColors.secondary),
                _PayStat(
                    label: 'hr.payroll.total_deductions'.tr(),
                    value:
                        '${run.totalDeductions.toStringAsFixed(0)} MAD',
                    color: AppColors.error),
                _PayStat(
                    label: 'hr.payroll.total_net'.tr(),
                    value:
                        '${run.totalNet.toStringAsFixed(0)} MAD',
                    color: AppColors.success),
              ],
            ),
            if (onApprove != null || onSend != null) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (onApprove != null)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text('hr.payroll.approve'.tr()),
                      onPressed: onApprove,
                    ),
                  if (onSend != null)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.send_outlined),
                      label: Text('hr.payroll.send_all'.tr()),
                      onPressed: onSend,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PayStat extends StatelessWidget {
  const _PayStat({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 9, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PayslipRow extends StatelessWidget {
  const _PayslipRow({
    required this.payslip,
    required this.onDownload,
  });
  final PayslipModel payslip;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: () => context.push(
          '/school-admin/payslip/${payslip.id}',
          extra: payslip,
        ),
        title: Text(payslip.employeeName),
        subtitle: Text(payslip.department ?? ''),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${payslip.netSalary.toStringAsFixed(0)} MAD',
                  style: const TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '- ${payslip.totalDeductions.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.error),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              icon: const Icon(Icons.download_outlined),
              onPressed: onDownload,
            ),
          ],
        ),
      ),
    );
  }
}

class _PayrollHistoryCard extends StatelessWidget {
  const _PayrollHistoryCard({required this.run, required this.onTap});
  final PayrollRunModel run;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.payments_outlined,
            color: AppColors.primary),
        title: Text(run.monthYear),
        subtitle: Text(
          'Net: ${run.totalNet.toStringAsFixed(0)} MAD',
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: run.status == 'paid'
                ? Colors.green.shade50
                : run.status == 'approved'
                    ? Colors.blue.shade50
                    : Colors.orange.shade50,
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: Text(
            'hr.payroll.status.${run.status}'.tr(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: run.status == 'paid'
                  ? Colors.green.shade700
                  : run.status == 'approved'
                      ? Colors.blue.shade700
                      : Colors.orange.shade700,
            ),
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
