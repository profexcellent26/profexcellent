import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/hr/data/models/leave_balance_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/payslip_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/staff_attendance_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/staff_profile_model.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';

class StaffDetailScreen extends StatefulWidget {
  const StaffDetailScreen({super.key, required this.staffId});
  final String staffId;

  @override
  State<StaffDetailScreen> createState() => _StaffDetailScreenState();
}

class _StaffDetailScreenState extends State<StaffDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  int _attMonth = DateTime.now().month;
  int _attYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prov = context.read<HrProvider>();
      await prov.loadStaffById(widget.staffId);
      if (!mounted) return;
      final profile = prov.staffDetail;
      if (profile != null) {
        prov.loadLeaveBalance(widget.staffId);
        prov.loadEmployeeAttendance(
          widget.staffId,
          month: _attMonth,
          year: _attYear,
        );
        prov.loadEmployeePayslips(widget.staffId);
      }
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<HrProvider>();
    final profile = prov.staffDetail;

    return Scaffold(
      body: prov.state == HrUiState.loading && profile == null
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.profile)
          : profile == null
              ? Center(child: Text('app.error.not_found'.tr()))
              : _buildContent(context, profile, prov),
    );
  }

  Widget _buildContent(
    BuildContext context,
    StaffProfileModel profile,
    HrProvider prov,
  ) {
    final initials = profile.fullName
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    return NestedScrollView(
      headerSliverBuilder: (ctx, inner) => [
        SliverAppBar(
          expandedHeight: 220,
          pinned: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  context.push('/school-admin/staff/${widget.staffId}/edit'),
              tooltip: 'hr.staff.edit'.tr(),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, profile, prov),
              color: AppColors.error,
              tooltip: 'hr.staff.delete'.tr(),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            title: Text(profile.fullName,
                style: const TextStyle(fontSize: 16)),
            background: _StaffHeroHeader(
                profile: profile, initials: initials),
          ),
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabs: [
              Tab(text: 'teachers.tabs.profile'.tr()),
              Tab(text: 'hr.attendance.title'.tr()),
              Tab(text: 'hr.leave.title'.tr()),
              Tab(text: 'hr.payslip.title'.tr()),
            ],
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabs,
        children: [
          _ProfileTab(profile: profile),
          _AttendanceTab(
            records: prov.monthlyAttendance,
            summary: prov.attendanceSummary,
            month: _attMonth,
            year: _attYear,
            onMonthChanged: (m, y) {
              setState(() { _attMonth = m; _attYear = y; });
              prov.loadEmployeeAttendance(
                widget.staffId,
                month: m,
                year: y,
              );
            },
          ),
          _LeavesTab(
            balances: prov.leaveBalances,
            requests: prov.leaveRequests
                .where((r) => r.employeeId == widget.staffId)
                .toList(),
            staffId: widget.staffId,
          ),
          _PayslipsTab(
            payslips: prov.employeePayslips,
            onDownload: (id) async {
              await prov.downloadPayslip(id);
              if (!context.mounted) return;
              ProfSnackbar.show(
                context,
                variant: ProfSnackbarVariant.info,
                message: 'hr.payslip.download'.tr(),
              );
            },
          ),
        ],
      ),
    );
  }

  void _confirmDelete(
    BuildContext ctx,
    StaffProfileModel profile,
    HrProvider prov,
  ) {
    ProfDialog.show(
      ctx,
      variant: ProfDialogVariant.warning,
      title: 'hr.staff.delete.confirm.title'.tr(),
      message: 'hr.staff.delete.confirm.message'.tr(),
      confirmLabel: 'app.delete'.tr(),
      cancelLabel: 'app.cancel'.tr(),
      onConfirm: () async {
        await prov.deleteStaff(widget.staffId);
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
            message: 'hr.staff.delete.success'.tr(),
          );
          context.pop();
        }
      },
    );
  }
}

class _StaffHeroHeader extends StatelessWidget {
  const _StaffHeroHeader({
    required this.profile,
    required this.initials,
  });
  final StaffProfileModel profile;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.secondary,
            AppColors.secondary.withValues(alpha: 0.7),
          ],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ProfAvatar(
                imageUrl: profile.photoUrl,
                initials: initials,
                size: ProfAvatarSize.xlarge,
                status: profile.status == 'active'
                    ? ProfAvatarStatus.online
                    : ProfAvatarStatus.offline,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                profile.employeeId,
                style: AppTextStyles.forLocale(context,
                    color: Colors.white70, size: 13, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Profile tab ───────────────────────────────────────────────────────────────

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.profile});
  final StaffProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat.yMMMd();
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        _InfoRow('hr.staff.department.${profile.department}'.tr(), 
            Icons.business_outlined),
        if (profile.jobTitle != null)
          _InfoRow(profile.jobTitle!, Icons.work_outline),
        if (profile.phone != null)
          _InfoRow(profile.phone!, Icons.phone_outlined),
        if (profile.address != null)
          _InfoRow(profile.address!, Icons.location_on_outlined),
        if (profile.joinDate != null)
          _InfoRow(
            fmt.format(profile.joinDate!),
            Icons.calendar_today_outlined,
          ),
        _InfoRow(
          'teachers.contract.${profile.contractType}'.tr(),
          Icons.description_outlined,
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.value, this.icon);
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 14,
                weight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Attendance tab ────────────────────────────────────────────────────────────

class _AttendanceTab extends StatelessWidget {
  const _AttendanceTab({
    required this.records,
    required this.summary,
    required this.month,
    required this.year,
    required this.onMonthChanged,
  });
  final List<StaffAttendanceModel> records;
  final AttendanceSummary summary;
  final int month;
  final int year;
  final void Function(int month, int year) onMonthChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        _MonthYearSelector(
          month: month,
          year: year,
          onChange: onMonthChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        _AttendanceCalendar(
          month: month,
          year: year,
          records: records,
        ),
        const SizedBox(height: AppSpacing.md),
        _AttendanceSummaryRow(summary: summary),
      ],
    );
  }
}

class _MonthYearSelector extends StatelessWidget {
  const _MonthYearSelector({
    required this.month,
    required this.year,
    required this.onChange,
  });
  final int month;
  final int year;
  final void Function(int m, int y) onChange;

  static const _months = [
    'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun',
    'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () {
            final prev = month == 1
                ? DateTime(year - 1, 12)
                : DateTime(year, month - 1);
            onChange(prev.month, prev.year);
          },
        ),
        Expanded(
          child: Center(
            child: Text(
              '${_months[month - 1]} $year',
              style: AppTextStyles.forLocale(
                context,
                size: 16,
                weight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () {
            final next = month == 12
                ? DateTime(year + 1, 1)
                : DateTime(year, month + 1);
            onChange(next.month, next.year);
          },
        ),
      ],
    );
  }
}

class _AttendanceCalendar extends StatelessWidget {
  const _AttendanceCalendar({
    required this.month,
    required this.year,
    required this.records,
  });
  final int month;
  final int year;
  final List<StaffAttendanceModel> records;

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateUtils.getDaysInMonth(year, month);
    final recordMap = {
      for (final r in records)
        DateFormat('yyyy-MM-dd').format(r.date): r.status,
    };

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        childAspectRatio: 1,
      ),
      itemCount: daysInMonth,
      itemBuilder: (ctx, i) {
        final day = i + 1;
        final key =
            DateFormat('yyyy-MM-dd').format(DateTime(year, month, day));
        final status = recordMap[key];
        return _DayCell(day: day, status: status);
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, this.status});
  final int day;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final bg = switch (status) {
      'present' => Colors.green.shade400,
      'absent' => Colors.red.shade400,
      'late' => Colors.orange.shade400,
      'half_day' => Colors.amber.shade400,
      'on_leave' => Colors.blue.shade300,
      _ => Theme.of(context).colorScheme.surfaceContainerHighest,
    };

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: Text(
          '$day',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: status != null ? Colors.white : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }
}

class _AttendanceSummaryRow extends StatelessWidget {
  const _AttendanceSummaryRow({required this.summary});
  final AttendanceSummary summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _SummaryChip(
            label: 'app.present'.tr(),
            count: summary.present,
            color: Colors.green),
        const SizedBox(width: AppSpacing.sm),
        _SummaryChip(
            label: 'app.absent'.tr(),
            count: summary.absent,
            color: Colors.red),
        const SizedBox(width: AppSpacing.sm),
        _SummaryChip(
            label: 'hr.leave.title'.tr(),
            count: summary.onLeave,
            color: Colors.blue),
      ],
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.count,
    required this.color,
  });
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: color),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 10, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Leaves tab ─────────────────────────────────────────────────────────────────

class _LeavesTab extends StatelessWidget {
  const _LeavesTab({
    required this.balances,
    required this.requests,
    required this.staffId,
  });
  final List<LeaveBalanceModel> balances;
  final List<dynamic> requests;
  final String staffId;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ...balances.map((b) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _BalanceCard(balance: b),
            )),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          icon: const Icon(Icons.event_busy_outlined),
          label: Text('hr.leave.request'.tr()),
          onPressed: () => context.push(
            '/school-admin/staff/$staffId/leave-request',
          ),
        ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});
  final LeaveBalanceModel balance;

  @override
  Widget build(BuildContext context) {
    final hex = balance.colorHex.replaceAll('#', '');
    final color = Color(int.parse('FF$hex', radix: 16));

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'hr.leave.type.${balance.leaveTypeName}'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: color,
                  size: 14,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              _BalanceStat(
                label: 'hr.leave.balance.entitled'.tr(),
                value: '${balance.entitledDays.toStringAsFixed(0)}j',
                color: color,
              ),
              _BalanceStat(
                label: 'hr.leave.balance.used'.tr(),
                value: '${balance.usedDays.toStringAsFixed(0)}j',
                color: Colors.orange,
              ),
              _BalanceStat(
                label: 'hr.leave.balance.remaining'.tr(),
                value:
                    '${balance.remainingDays.toStringAsFixed(0)}j',
                color: Colors.green,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: balance.usageRatio,
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceStat extends StatelessWidget {
  const _BalanceStat({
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
          Text(value,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color)),
          Text(label,
              style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

// ── Payslips tab ──────────────────────────────────────────────────────────────

class _PayslipsTab extends StatelessWidget {
  const _PayslipsTab({
    required this.payslips,
    required this.onDownload,
  });
  final List<PayslipModel> payslips;
  final void Function(String id) onDownload;

  @override
  Widget build(BuildContext context) {
    if (payslips.isEmpty) {
      return Center(
        child: Text(
          'hr.payslip.empty'.tr(),
          style: AppTextStyles.forLocale(
            context,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            size: 14,
                  weight: FontWeight.w400),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: payslips.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (ctx, i) {
        final ps = payslips[i];
        return ListTile(
          leading: const Icon(Icons.receipt_long_outlined,
              color: AppColors.primary),
          title: Text(ps.monthYear),
          subtitle: Text(
            'Net: ${ps.netSalary.toStringAsFixed(0)} MAD',
            style: const TextStyle(
                color: AppColors.success, fontWeight: FontWeight.w700),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.download_outlined),
            onPressed: () => onDownload(ps.id),
          ),
          onTap: () => context.push(
            '/school-admin/payslip/${ps.id}',
            extra: ps,
          ),
        );
      },
    );
  }
}
