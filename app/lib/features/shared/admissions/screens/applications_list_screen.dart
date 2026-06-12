import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_chip.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_form_model.dart';
import 'package:profexcellent/features/shared/admissions/providers/admissions_provider.dart';

class ApplicationsListScreen extends StatefulWidget {
  const ApplicationsListScreen({super.key, this.initialStatus});
  final String? initialStatus;

  @override
  State<ApplicationsListScreen> createState() =>
      _ApplicationsListScreenState();
}

class _ApplicationsListScreenState extends State<ApplicationsListScreen> {
  final _scroll = ScrollController();
  String _query = '';
  String? _status;

  static const _statuses = [
    'submitted',
    'under_review',
    'interview_scheduled',
    'accepted',
    'rejected',
    'enrolled',
  ];

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<AdmissionsProvider>();
      prov.loadApplications(
        status: _status,
        academicYearId: prov.currentYear?.id,
      );
    });
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >
        _scroll.position.maxScrollExtent - 200) {
      context.read<AdmissionsProvider>().loadMore();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdmissionsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('admissions.title'.tr()),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => prov.loadApplications(
          status: _status,
          academicYearId: prov.currentYear?.id,
          search: _query.isEmpty ? null : _query,
        ),
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
              sliver: SliverToBoxAdapter(
                child: ProfSearchBar(
                  hint: 'admissions.search'.tr(),
                  onSearch: (q) {
                    _query = q;
                    prov.loadApplications(
                      status: _status,
                      academicYearId: prov.currentYear?.id,
                      search: q.isEmpty ? null : q,
                    );
                  },
                  onChanged: (q) => _query = q,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              sliver: SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _statusChip(null, 'app.all'.tr()),
                      ..._statuses.map((s) => Padding(
                            padding: const EdgeInsets.only(
                                left: AppSpacing.xs),
                            child: _statusChip(s,
                                'admissions.status.$s'.tr()),
                          )),
                    ],
                  ),
                ),
              ),
            ),
            if (prov.state == AdmissionsUiState.loading &&
                prov.applications.isEmpty)
              const SliverFillRemaining(
                child: ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem),
              )
            else if (prov.state == AdmissionsUiState.error)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        (prov.errorKey ?? 'app.error.generic').tr(),
                        style: const TextStyle(color: AppColors.error),
                      ),
                      TextButton(
                        onPressed: () => prov.loadApplications(),
                        child: Text('app.retry'.tr()),
                      ),
                    ],
                  ),
                ),
              )
            else if (prov.applications.isEmpty)
              SliverFillRemaining(
                child: ProfEmptyState(
                  icon: Icons.description_outlined,
                  title: 'admissions.empty.title'.tr(),
                  subtitle: 'admissions.empty.subtitle'.tr(),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.md),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) {
                      if (i >= prov.applications.length) {
                        return prov.loadingMore
                            ? const Padding(
                                padding: EdgeInsets.all(AppSpacing.md),
                                child: Center(
                                    child: CircularProgressIndicator(
                                        color: AppColors.primary)),
                              )
                            : const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(
                            bottom: AppSpacing.sm),
                        child: _AppCard(
                            application: prov.applications[i]),
                      );
                    },
                    childCount: prov.applications.length +
                        (prov.loadingMore ? 1 : 0),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String? s, String label) {
    return ProfChip(
      label: label,
      variant: ProfChipVariant.filter,
      selected: _status == s,
      onSelected: (_) {
        setState(() => _status = s);
        context.read<AdmissionsProvider>().loadApplications(
              status: s,
              academicYearId:
                  context.read<AdmissionsProvider>().currentYear?.id,
              search: _query.isEmpty ? null : _query,
            );
      },
    );
  }
}

class _AppCard extends StatelessWidget {
  const _AppCard({required this.application});
  final AdmissionFormModel application;

  @override
  Widget build(BuildContext context) {
    final (statusColor, statusBg) = _statusColors(application.status);
    final fmt = DateFormat('dd/MM/yyyy');

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.medium),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        onTap: () => context
            .push('/school-admin/admissions/${application.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      application.applicantFullName,
                      style: AppTextStyles.forLocale(
                        context,
                        size: 15,
                        weight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius:
                          BorderRadius.circular(AppRadius.small),
                    ),
                    child: Text(
                      'admissions.status.${application.status}'.tr(),
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: statusColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(Icons.badge_outlined,
                      size: 13,
                      color: AppColors.primary),
                  const SizedBox(width: 4),
                  Text(
                    application.applicationNumber,
                    style: AppTextStyles.forLocale(
                      context,
                      color: AppColors.primary,
                      size: 12,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  if (application.applyingForClass != null) ...[
                    Icon(Icons.school_outlined,
                        size: 13,
                        color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text(
                      application.applyingForClass!,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (application.fatherName != null)
                Row(
                  children: [
                    Icon(Icons.person_outline,
                        size: 13,
                        color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text(
                      application.fatherName!,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.grey),
                    ),
                    if (application.fatherPhone != null) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        application.fatherPhone!,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ],
                ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    fmt.format(application.submittedAt),
                    style: const TextStyle(
                        fontSize: 11, color: Colors.grey),
                  ),
                  if (application.daysSince > 0)
                    Text(
                      '${application.daysSince} ${'admissions.days_ago'.tr()}',
                      style: TextStyle(
                          fontSize: 11,
                          color: application.daysSince > 7
                              ? AppColors.error
                              : Colors.grey),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static (Color, Color) _statusColors(String s) => switch (s) {
        'accepted' => (Colors.green.shade700, Colors.green.shade50),
        'rejected' => (Colors.red.shade700, Colors.red.shade50),
        'enrolled' => (Colors.teal.shade700, Colors.teal.shade50),
        'interview_scheduled' => (
            Colors.blue.shade700,
            Colors.blue.shade50
          ),
        'under_review' => (
            Colors.orange.shade700,
            Colors.orange.shade50
          ),
        'waitlisted' => (
            Colors.purple.shade700,
            Colors.purple.shade50
          ),
        _ => (Colors.grey.shade700, Colors.grey.shade100),
      };
}
