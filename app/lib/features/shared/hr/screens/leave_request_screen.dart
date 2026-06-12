import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/locator.dart';

class LeaveRequestScreen extends StatefulWidget {
  const LeaveRequestScreen({super.key});

  @override
  State<LeaveRequestScreen> createState() =>
      _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends State<LeaveRequestScreen> {
  String? _selectedTypeId;
  DateTime? _startDate;
  DateTime? _endDate;
  final _reasonCtrl = TextEditingController();
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prov = context.read<HrProvider>();
      await prov.loadLeaveTypes();
      _currentUserId = locator<AuthProvider>().user?.id;
      if (!mounted) return;
      if (_currentUserId != null) {
        prov.loadLeaveBalance(_currentUserId!);
        prov.loadLeaveRequests(employeeId: _currentUserId);
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  int get _totalDays {
    if (_startDate == null || _endDate == null) return 0;
    return _endDate!.difference(_startDate!).inDays + 1;
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<HrProvider>();
    final balanceMap = {
      for (final b in prov.leaveBalances) b.leaveTypeId: b,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text('hr.leave.request'.tr()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Leave type selector
          Text(
            'hr.leave.title'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 13,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (prov.leaveTypes.isEmpty)
            const CircularProgressIndicator(color: AppColors.primary)
          else
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: prov.leaveTypes.map((t) {
                final hex = t.colorHex.replaceAll('#', '');
                final color =
                    Color(int.parse('FF$hex', radix: 16));
                final bal = balanceMap[t.id];
                final selected = _selectedTypeId == t.id;
                return ChoiceChip(
                  label: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'hr.leave.type.${t.name}'.tr(),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : color,
                        ),
                      ),
                      if (bal != null)
                        Text(
                          '${bal.remainingDays.toStringAsFixed(0)}j restants',
                          style: TextStyle(
                            fontSize: 10,
                            color: selected
                                ? Colors.white70
                                : Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                  selected: selected,
                  selectedColor: color,
                  backgroundColor: color.withValues(alpha: 0.08),
                  onSelected: (_) {
                    setState(() => _selectedTypeId = t.id);
                  },
                );
              }).toList(),
            ),
          const SizedBox(height: AppSpacing.lg),
          // Date range
          Row(
            children: [
              Expanded(
                child: _DateField(
                  label: 'app.start_date'.tr(),
                  date: _startDate,
                  onPicked: (d) => setState(() {
                    _startDate = d;
                    if (_endDate != null &&
                        _endDate!.isBefore(d)) {
                      _endDate = d;
                    }
                  }),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.arrow_forward, color: AppColors.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _DateField(
                  label: 'app.end_date'.tr(),
                  date: _endDate,
                  firstDate: _startDate,
                  onPicked: (d) => setState(() => _endDate = d),
                ),
              ),
            ],
          ),
          if (_startDate != null && _endDate != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${'hr.leave.days_calculated'.tr()}: $_totalDays j',
              style: AppTextStyles.forLocale(
                context,
                color: AppColors.secondary,
                size: 13,
                weight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          ProfTextField(
            controller: _reasonCtrl,
            label: 'app.reason'.tr(),
            maxLines: 3,
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.send_outlined),
            label: Text('app.submit'.tr()),
            onPressed: prov.state == HrUiState.loading
                ? null
                : () => _submit(prov),
          ),
          const SizedBox(height: AppSpacing.xl),
          Divider(),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'hr.leave.history'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 14,
              weight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (prov.leaveRequests.isEmpty)
            ProfEmptyState(
              icon: Icons.event_available_outlined,
              title: 'app.empty.title'.tr(),
              subtitle: 'hr.leave.empty.subtitle'.tr(),
            )
          else
            ...prov.leaveRequests
                .where(
                  (r) => r.employeeId == _currentUserId,
                )
                .map((r) {
              final hex =
                  (r.leaveTypeColor ?? '#4F46E5').replaceAll('#', '');
              final color =
                  Color(int.parse('FF$hex', radix: 16));
              return Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ListTile(
                  leading: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  title: Text(
                    r.leaveTypeName != null
                        ? 'hr.leave.type.${r.leaveTypeName}'.tr()
                        : '',
                  ),
                  subtitle: Text(
                    '${DateFormat('dd/MM').format(r.startDate)} → ${DateFormat('dd/MM/yyyy').format(r.endDate)}',
                  ),
                  trailing: _StatusChip(status: r.status),
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _submit(HrProvider prov) async {
    if (_selectedTypeId == null) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.warning,
        message: 'hr.leave.select_type'.tr(),
      );
      return;
    }
    if (_startDate == null || _endDate == null) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.warning,
        message: 'hr.leave.select_dates'.tr(),
      );
      return;
    }

    await prov.submitLeaveRequest({
      'leave_type_id': _selectedTypeId,
      'start_date': DateFormat('yyyy-MM-dd').format(_startDate!),
      'end_date': DateFormat('yyyy-MM-dd').format(_endDate!),
      'reason': _reasonCtrl.text.trim(),
    });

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
        message: 'hr.leave.submitted'.tr(),
      );
      setState(() {
        _selectedTypeId = null;
        _startDate = null;
        _endDate = null;
        _reasonCtrl.clear();
      });
    }
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.date,
    required this.onPicked,
    this.firstDate,
  });
  final String label;
  final DateTime? date;
  final DateTime? firstDate;
  final void Function(DateTime) onPicked;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.small),
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? now,
          firstDate: firstDate ?? now,
          lastDate: DateTime(now.year + 2),
        );
        if (picked != null) onPicked(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
          suffixIcon:
              const Icon(Icons.calendar_today_outlined, size: 16),
        ),
        child: Text(
          date != null ? DateFormat('dd/MM/yy').format(date!) : '',
          style: AppTextStyles.forLocale(
            context,
            size: 14,
            weight: FontWeight.w400,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (color, bg) = switch (status) {
      'approved' => (Colors.green.shade700, Colors.green.shade50),
      'rejected' => (Colors.red.shade700, Colors.red.shade50),
      'cancelled' => (Colors.grey.shade700, Colors.grey.shade100),
      _ => (Colors.orange.shade700, Colors.orange.shade50),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        'hr.leave.status.$status'.tr(),
        style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
