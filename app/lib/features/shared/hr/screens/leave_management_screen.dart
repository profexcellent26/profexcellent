import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/hr/data/models/leave_request_model.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';

class LeaveManagementScreen extends StatefulWidget {
  const LeaveManagementScreen({super.key});

  @override
  State<LeaveManagementScreen> createState() => _LeaveManagementScreenState();
}

class _LeaveManagementScreenState extends State<LeaveManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HrProvider>().loadLeaveRequests();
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

    return Scaffold(
      appBar: AppBar(
        title: Text('hr.leave.title'.tr()),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: 'hr.leave.status.pending'.tr()),
            Tab(text: 'hr.leave.status.approved'.tr()),
            Tab(text: 'hr.leave.status.rejected'.tr()),
          ],
        ),
      ),
      body: prov.state == HrUiState.loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : TabBarView(
              controller: _tabs,
              children: [
                _RequestList(
                  requests: prov.leaveRequests
                      .where((r) => r.status == 'pending')
                      .toList(),
                  showActions: true,
                ),
                _RequestList(
                  requests: prov.leaveRequests
                      .where((r) => r.status == 'approved')
                      .toList(),
                ),
                _RequestList(
                  requests: prov.leaveRequests
                      .where((r) => r.status == 'rejected')
                      .toList(),
                ),
              ],
            ),
    );
  }
}

class _RequestList extends StatelessWidget {
  const _RequestList({required this.requests, this.showActions = false});
  final List<LeaveRequestModel> requests;
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return ProfEmptyState(
        icon: Icons.event_available_outlined,
        title: 'app.empty.title'.tr(),
        subtitle: 'hr.leave.empty.subtitle'.tr(),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () =>
          context.read<HrProvider>().loadLeaveRequests(),
      child: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: requests.length,
        itemBuilder: (ctx, i) => _RequestCard(
          request: requests[i],
          showActions: showActions,
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request, required this.showActions});
  final LeaveRequestModel request;
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final hex = (request.leaveTypeColor ?? '#4F46E5').replaceAll('#', '');
    final color = Color(int.parse('FF$hex', radix: 16));

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        onTap: showActions
            ? () => _showReviewSheet(context)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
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
                  Expanded(
                    child: Text(
                      request.employeeName ??
                          'Employee ${request.employeeId}',
                      style: AppTextStyles.forLocale(
                        context,
                        size: 15,
                        weight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface),
                    ),
                  ),
                  _StatusBadge(status: request.status),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                request.leaveTypeName != null
                    ? 'hr.leave.type.${request.leaveTypeName}'.tr()
                    : '',
                style: AppTextStyles.forLocale(
                  context,
                  color: color,
                  size: 13,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(Icons.date_range_outlined,
                      size: 14,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6)),
                  const SizedBox(width: 4),
                  Text(
                    '${_fmtDate(request.startDate)} → ${_fmtDate(request.endDate)}'
                    '  (${request.totalDays.toStringAsFixed(0)}j)',
                    style: AppTextStyles.forLocale(
                      context,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                      size: 12,
                  weight: FontWeight.w400),
                  ),
                ],
              ),
              if (request.reason != null &&
                  request.reason!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  request.reason!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.forLocale(
                    context,
                    size: 12,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5),
                  weight: FontWeight.w400),
                ),
              ],
              if (showActions) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error),
                      onPressed: () =>
                          _showReviewSheet(context, preselect: 'rejected'),
                      child: Text('hr.leave.review.reject'.tr()),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () =>
                          _showReviewSheet(context, preselect: 'approved'),
                      child: Text('hr.leave.review.approve'.tr()),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showReviewSheet(BuildContext context, {String? preselect}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
      ),
      builder: (ctx) => _ReviewSheet(
        request: request,
        initialStatus: preselect,
      ),
    );
  }

  String _fmtDate(DateTime d) => DateFormat('dd/MM').format(d);
}

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({required this.request, this.initialStatus});
  final LeaveRequestModel request;
  final String? initialStatus;

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  late String _status;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus ?? 'approved';
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request;
    final prov = context.read<HrProvider>();
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            req.employeeName ?? '',
            style: AppTextStyles.forLocale(
              context,
              size: 18,
              weight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface),
          ),
          if (req.leaveTypeName != null)
            Text(
              'hr.leave.type.${req.leaveTypeName}'.tr(),
              style: AppTextStyles.forLocale(
                  context, color: AppColors.secondary, size: 14,
                  weight: FontWeight.w400),
            ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${DateFormat('dd/MM/yyyy').format(req.startDate)}'
            ' → ${DateFormat('dd/MM/yyyy').format(req.endDate)}'
            '  (${req.totalDays.toStringAsFixed(0)}j)',
          ),
          if (req.reason != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(req.reason!,
                style: const TextStyle(color: Colors.grey)),
          ],
          const Divider(height: AppSpacing.lg),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'approved',
                label: Text('hr.leave.review.approve'.tr()),
                icon: const Icon(Icons.check),
              ),
              ButtonSegment(
                value: 'rejected',
                label: Text('hr.leave.review.reject'.tr()),
                icon: const Icon(Icons.close),
              ),
            ],
            selected: {_status},
            onSelectionChanged: (s) =>
                setState(() => _status = s.first),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _noteCtrl,
            decoration: InputDecoration(
              labelText: 'hr.leave.review.note'.tr(),
              border: const OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _status == 'approved'
                    ? AppColors.success
                    : AppColors.error,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () async {
                Navigator.of(context).pop();
                await prov.reviewLeaveRequest(
                  req.id,
                  _status,
                  _noteCtrl.text.trim().isEmpty
                      ? null
                      : _noteCtrl.text.trim(),
                );
                if (!context.mounted) return;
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
                    message: _status == 'approved'
                        ? 'hr.leave.approved'.tr()
                        : 'hr.leave.rejected'.tr(),
                  );
                }
              },
              child: Text(
                _status == 'approved'
                    ? 'hr.leave.review.approve'.tr()
                    : 'hr.leave.review.reject'.tr(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (color, bgColor) = switch (status) {
      'approved' => (Colors.green.shade700, Colors.green.shade50),
      'rejected' => (Colors.red.shade700, Colors.red.shade50),
      'cancelled' => (Colors.grey.shade700, Colors.grey.shade100),
      _ => (Colors.orange.shade700, Colors.orange.shade50),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        'hr.leave.status.$status'.tr(),
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
