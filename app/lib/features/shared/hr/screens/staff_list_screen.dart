import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_badge.dart';
import 'package:profexcellent/core/widgets/prof_chip.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/hr/data/models/staff_profile_model.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  @override
  State<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends State<StaffListScreen> {
  final _scroll = ScrollController();
  String _query = '';
  String? _department;
  String? _status;

  static const _departments = [
    'administration', 'accounting', 'maintenance',
    'security', 'canteen', 'other',
  ];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HrProvider>().loadStaff();
    });
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
      context.read<HrProvider>().loadMore();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<HrProvider>();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => context.push('/school-admin/staff/new'),
        child: const Icon(Icons.person_add_alt_1),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => prov.loadStaff(
          search: _query.isEmpty ? null : _query,
          department: _department,
          status: _status,
        ),
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
              sliver: SliverToBoxAdapter(
                child: ProfSearchBar(
                  hint: 'hr.staff.search'.tr(),
                  onSearch: (q) {
                    _query = q;
                    prov.loadStaff(
                      search: q.isEmpty ? null : q,
                      department: _department,
                      status: _status,
                    );
                  },
                  onChanged: (q) => _query = q,
                ),
              ),
            ),
            // Department chips
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              sliver: SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _deptChip(null, 'app.all'.tr()),
                      ..._departments.map((d) => Padding(
                            padding: const EdgeInsets.only(left: AppSpacing.xs),
                            child: _deptChip(d,
                                'hr.staff.department.$d'.tr()),
                          )),
                    ],
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
            if (prov.state == HrUiState.loading && prov.staff.isEmpty)
              const SliverFillRemaining(
                child: ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem),
              )
            else if (prov.state == HrUiState.error)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        (prov.errorKey ?? 'app.error.generic').tr(),
                        style: AppTextStyles.forLocale(context,
                            color: AppColors.error,
                            size: 15,
                            weight: FontWeight.w600),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextButton(
                        onPressed: () => prov.loadStaff(),
                        child: Text('app.retry'.tr()),
                      ),
                    ],
                  ),
                ),
              )
            else if (prov.state == HrUiState.empty || prov.staff.isEmpty)
              SliverFillRemaining(
                child: ProfEmptyState(
                  icon: Icons.badge_outlined,
                  title: 'hr.staff.empty.title'.tr(),
                  subtitle: 'hr.staff.empty.subtitle'.tr(),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.md),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      if (i >= prov.staff.length) {
                        return prov.loadingMore
                            ? const Padding(
                                padding: EdgeInsets.all(AppSpacing.md),
                                child: Center(
                                  child: CircularProgressIndicator(
                                      color: AppColors.primary),
                                ),
                              )
                            : const SizedBox.shrink();
                      }
                      return Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _StaffCard(staff: prov.staff[i]),
                      );
                    },
                    childCount: prov.staff.length + (prov.loadingMore ? 1 : 0),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _deptChip(String? dept, String label) {
    return ProfChip(
      label: label,
      variant: ProfChipVariant.filter,
      selected: _department == dept,
      onSelected: (_) {
        setState(() => _department = dept);
        context.read<HrProvider>().loadStaff(
              search: _query.isEmpty ? null : _query,
              department: dept,
              status: _status,
            );
      },
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({required this.staff});
  final StaffProfileModel staff;

  @override
  Widget build(BuildContext context) {
    final initials = staff.fullName
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    final statusDot = switch (staff.status) {
      'inactive' => ProfAvatarStatus.busy,
      'on_leave' => ProfAvatarStatus.offline,
      _ => ProfAvatarStatus.online,
    };

    final badgeType = switch (staff.status) {
      'inactive' => ProfStatusBadgeType.inactive,
      'on_leave' => ProfStatusBadgeType.pending,
      _ => ProfStatusBadgeType.active,
    };

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.medium),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        onTap: () => context.push('/school-admin/staff/${staff.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              ProfAvatar(
                imageUrl: staff.photoUrl,
                initials: initials,
                size: ProfAvatarSize.large,
                status: statusDot,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            staff.fullName,
                            style: AppTextStyles.forLocale(
                              context,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 15,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        ProfBadge.status(
                          label: _statusLabel(staff.status),
                          statusType: badgeType,
                        ),
                      ],
                    ),
                    if (staff.jobTitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        staff.jobTitle!,
                        style: AppTextStyles.forLocale(
                          context,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.65),
                          size: 13,
                          weight: FontWeight.w400,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        _DeptBadge(department: staff.department),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          staff.employeeId,
                          style: AppTextStyles.forLocale(
                            context,
                            color: AppColors.primary,
                            size: 11,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _statusLabel(String s) => switch (s) {
        'inactive' => 'app.inactive'.tr(),
        'on_leave' => 'hr.leave.status.approved'.tr(),
        _ => 'app.active'.tr(),
      };
}

class _DeptBadge extends StatelessWidget {
  const _DeptBadge({required this.department});
  final String department;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        'hr.staff.department.$department'.tr(),
        style: AppTextStyles.forLocale(
          context,
          color: AppColors.secondary,
          size: 11,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}
