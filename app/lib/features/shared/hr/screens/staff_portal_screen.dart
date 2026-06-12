import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/locator.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/hr/data/models/leave_balance_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/payslip_model.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';

class StaffPortalScreen extends StatefulWidget {
  const StaffPortalScreen({super.key});

  @override
  State<StaffPortalScreen> createState() => _StaffPortalScreenState();
}

class _StaffPortalScreenState extends State<StaffPortalScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _userId = locator<AuthProvider>().user?.id;
      if (!mounted || _userId == null) return;
      final prov = context.read<HrProvider>();
      prov.loadStaffById(_userId!);
      prov.loadLeaveBalance(_userId!);
      prov.loadLeaveRequests(employeeId: _userId);
      prov.loadEmployeePayslips(_userId!);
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
      appBar: AppBar(
        title: Text('teachers.portal.title'.tr()),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: 'teachers.tabs.profile'.tr()),
            Tab(text: 'hr.leave.title'.tr()),
            Tab(text: 'hr.payslip.title'.tr()),
          ],
        ),
      ),
      body: prov.state == HrUiState.loading && profile == null
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.profile)
          : TabBarView(
              controller: _tabs,
              children: [
                _PortalProfileTab(profile: profile),
                _PortalLeaveTab(
                  balances: prov.leaveBalances,
                  userId: _userId,
                ),
                _PortalPayslipsTab(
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
}

class _PortalProfileTab extends StatelessWidget {
  const _PortalProfileTab({this.profile});
  final dynamic profile;

  @override
  Widget build(BuildContext context) {
    if (profile == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final initials = (profile.fullName as String)
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Center(
          child: ProfAvatar(
            imageUrl: profile.photoUrl,
            initials: initials,
            size: ProfAvatarSize.xlarge,
            status: profile.status == 'active'
                ? ProfAvatarStatus.online
                : ProfAvatarStatus.offline,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: Text(
            profile.fullName,
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 20,
              weight: FontWeight.w800,
            ),
          ),
        ),
        Center(
          child: Text(
            profile.employeeId,
            style: AppTextStyles.forLocale(
              context,
              color: AppColors.primary,
              size: 13,
              weight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _InfoRow(
          icon: Icons.business_outlined,
          label: 'hr.staff.department.${profile.department}'.tr(),
        ),
        if (profile.jobTitle != null)
          _InfoRow(
            icon: Icons.work_outline,
            label: profile.jobTitle!,
          ),
        if (profile.phone != null)
          _InfoRow(
            icon: Icons.phone_outlined,
            label: profile.phone!,
          ),
        if (profile.email.isNotEmpty)
          _InfoRow(
            icon: Icons.email_outlined,
            label: profile.email,
          ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.secondary),
      title: Text(label),
      dense: true,
    );
  }
}

class _PortalLeaveTab extends StatelessWidget {
  const _PortalLeaveTab({
    required this.balances,
    required this.userId,
  });
  final List<LeaveBalanceModel> balances;
  final String? userId;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.add_circle_outline),
          label: Text('hr.leave.request'.tr()),
          onPressed: () => context.push('/staff/leave'),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (balances.isEmpty)
          const Center(child: CircularProgressIndicator())
        else
          ...balances.map((b) {
            final hex = b.colorHex.replaceAll('#', '');
            final color = Color(int.parse('FF$hex', radix: 16));
            return Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'hr.leave.type.${b.leaveTypeName}'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: color,
                        size: 14,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        _Stat(label: 'hr.leave.balance.entitled'.tr(),
                            value: '${b.entitledDays.toStringAsFixed(0)}j',
                            color: color),
                        _Stat(label: 'hr.leave.balance.used'.tr(),
                            value: '${b.usedDays.toStringAsFixed(0)}j',
                            color: Colors.orange),
                        _Stat(label: 'hr.leave.balance.remaining'.tr(),
                            value: '${b.remainingDays.toStringAsFixed(0)}j',
                            color: Colors.green),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: b.usageRatio,
                        backgroundColor: color.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation(color),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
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
                  fontSize: 16, fontWeight: FontWeight.w800, color: color)),
          Text(label,
              style:
                  const TextStyle(fontSize: 10, color: Colors.grey),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _PortalPayslipsTab extends StatelessWidget {
  const _PortalPayslipsTab({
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
          style: const TextStyle(color: Colors.grey),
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
          onTap: () =>
              context.push('/staff/payslip/${ps.id}', extra: ps),
        );
      },
    );
  }
}
