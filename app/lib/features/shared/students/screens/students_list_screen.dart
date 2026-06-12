import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_badge.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_chip.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';

class StudentsListScreen extends StatefulWidget {
  const StudentsListScreen({
    super.key,
    this.autoLoadStudents = true,
  });

  /// When false, callers must invoke [StudentProvider.loadClasses] / [StudentProvider.loadStudents]
  /// (used in widget tests to avoid flaky post-frame scheduling across cases).
  final bool autoLoadStudents;

  @override
  State<StudentsListScreen> createState() => _StudentsListScreenState();
}

class _StudentsListScreenState extends State<StudentsListScreen> {
  final _scroll = ScrollController();
  String _query = '';
  String? _status;
  String? _classId;

  bool get _schoolAdmin =>
      GoRouterState.of(context).uri.path.startsWith('/school-admin');

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.autoLoadStudents) return;
      context.read<StudentProvider>().loadClasses();
      context.read<StudentProvider>().loadStudents();
    });
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
      context.read<StudentProvider>().loadMore();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  ProfStatusBadgeType _badgeType(String status) {
    switch (status) {
      case 'inactive':
        return ProfStatusBadgeType.inactive;
      case 'graduated':
        return ProfStatusBadgeType.pending;
      default:
        return ProfStatusBadgeType.active;
    }
  }

  String _statusLabel(BuildContext context, String status) {
    switch (status) {
      case 'inactive':
        return 'app.inactive'.tr();
      case 'graduated':
        return 'students.status.graduated'.tr();
      default:
        return 'app.active'.tr();
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<StudentProvider>();

    return Scaffold(
      floatingActionButton: _schoolAdmin
          ? SpeedDial(
              icon: Icons.add,
              activeIcon: Icons.close,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              children: [
                SpeedDialChild(
                  child: const Icon(Icons.person_add_alt_1),
                  label: 'students.add_manual'.tr(),
                  onTap: () => context.go('/school-admin/students/new'),
                ),
                SpeedDialChild(
                  child: const Icon(Icons.upload_file),
                  label: 'students.import_file'.tr(),
                  onTap: () => context.go('/school-admin/students/import'),
                ),
              ],
            )
          : null,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => prov.loadStudents(
          search: _query.isEmpty ? null : _query,
          classId: _classId,
          status: _status,
        ),
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (prov.fromOfflineCache && prov.students.isNotEmpty)
              SliverToBoxAdapter(
                child: Material(
                  color: AppColors.warning.withValues(alpha: 0.15),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.cloud_off_outlined,
                            color: AppColors.warning, size: 20),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'app.offline_cache_banner'.tr(),
                            style: AppTextStyles.forLocale(
                              context,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 13,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              sliver: SliverToBoxAdapter(
                child: ProfSearchBar(
                  hint: 'students.search_placeholder'.tr(),
                  onSearch: (q) {
                    _query = q;
                    prov.loadStudents(
                      search: q.isEmpty ? null : q,
                      classId: _classId,
                      status: _status,
                    );
                  },
                  onChanged: (q) => _query = q,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              sliver: SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ProfChip(
                        label: 'students.filter.all'.tr(),
                        variant: ProfChipVariant.filter,
                        selected: _status == null,
                        onSelected: (_) {
                          setState(() => _status = null);
                          prov.loadStudents(
                            search: _query.isEmpty ? null : _query,
                            classId: _classId,
                          );
                        },
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      ProfChip(
                        label: 'students.filter.active'.tr(),
                        variant: ProfChipVariant.filter,
                        selected: _status == 'active',
                        onSelected: (_) {
                          setState(() => _status = 'active');
                          prov.loadStudents(
                            search: _query.isEmpty ? null : _query,
                            classId: _classId,
                            status: 'active',
                          );
                        },
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      ProfChip(
                        label: 'students.filter.inactive'.tr(),
                        variant: ProfChipVariant.filter,
                        selected: _status == 'inactive',
                        onSelected: (_) {
                          setState(() => _status = 'inactive');
                          prov.loadStudents(
                            search: _query.isEmpty ? null : _query,
                            classId: _classId,
                            status: 'inactive',
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: SliverToBoxAdapter(
                child: prov.classesLoading && prov.classes.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ClassDropdown(
                            classes: prov.classes,
                            value: _classId,
                            onChanged: (v) {
                              setState(() => _classId = v);
                              prov.loadStudents(
                                search: _query.isEmpty ? null : _query,
                                classId: v,
                                status: _status,
                              );
                            },
                          ),
                          if (prov.classesErrorKey != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              prov.classesErrorKey!.tr(),
                              style: AppTextStyles.forLocale(
                                context,
                                color: AppColors.error,
                                size: 12,
                                weight: FontWeight.w500,
                              ),
                            ),
                            ProfButton(
                              label: 'app.retry'.tr(),
                              variant: ProfButtonVariant.text,
                              fullWidth: false,
                              onPressed: () => prov.loadClasses(),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
            if (prov.state == StudentUiState.loading && prov.students.isEmpty)
              const SliverFillRemaining(
                child: ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem),
              )
            else if (prov.state == StudentUiState.error)
              SliverFillRemaining(
                child: _StudentsListErrorBody(
                  errorKey: prov.errorKey ?? 'app.error.generic',
                  onRetry: () => prov.loadStudents(
                    search: _query.isEmpty ? null : _query,
                    classId: _classId,
                    status: _status,
                  ),
                ),
              )
            else if (prov.state == StudentUiState.empty ||
                prov.students.isEmpty)
              SliverFillRemaining(
                child: ProfEmptyState(
                  icon: Icons.groups_outlined,
                  title: 'students.empty.title'.tr(),
                  subtitle: 'students.empty.subtitle'.tr(),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      if (i >= prov.students.length) {
                        if (prov.loadingMore) {
                          return const Padding(
                            padding: EdgeInsets.all(AppSpacing.md),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }
                      final s = prov.students[i];
                      final base = _schoolAdmin
                          ? '/school-admin/students'
                          : '/teacher/students';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Material(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(AppRadius.medium),
                          child: InkWell(
                            borderRadius:
                                BorderRadius.circular(AppRadius.medium),
                            onTap: () => context.push('$base/${s.id}'),
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Row(
                                children: [
                                  Hero(
                                    tag: 'student-avatar-${s.id}',
                                    child: ProfAvatar(
                                      imageUrl: s.photoUrl,
                                      initials: s.fullName.isNotEmpty
                                          ? s.fullName
                                              .split(' ')
                                              .map((e) => e.isNotEmpty ? e[0] : '')
                                              .take(2)
                                              .join()
                                              .toUpperCase()
                                          : '?',
                                      size: ProfAvatarSize.medium,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.fullName,
                                          style: AppTextStyles.forLocale(
                                            context,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            size: 16,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          s.className ?? '—',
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
                                    ),
                                  ),
                                  ProfBadge.status(
                                    label: _statusLabel(context, s.status),
                                    statusType: _badgeType(s.status),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                    childCount:
                        prov.students.length + (prov.loadingMore ? 1 : 0),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StudentsListErrorBody extends StatelessWidget {
  const _StudentsListErrorBody({
    required this.errorKey,
    required this.onRetry,
  });

  final String errorKey;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (errorKey == 'auth.session_expired') {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'auth.session_expired'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 16,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              ProfButton(
                label: 'auth.login'.tr(),
                fullWidth: true,
                onPressed: () => context.go('/login'),
              ),
            ],
          ),
        ),
      );
    }

    if (errorKey == 'app.error.permission_denied') {
      return ProfEmptyState(
        icon: Icons.lock_outline,
        title: 'app.error.permission_denied'.tr(),
        subtitle: 'app.error.permission_denied_hint'.tr(),
        actionLabel: 'app.back'.tr(),
        onAction: () => context.pop(),
      );
    }

    final isServer = errorKey == 'app.error.server_support';
    final showRetry = errorKey == 'app.error.network' ||
        errorKey == 'app.error.generic' ||
        errorKey == 'app.error.server' ||
        isServer;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isServer ? Icons.cloud_off_outlined : Icons.error_outline,
              size: 48,
              color: AppColors.error.withValues(alpha: 0.8),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              errorKey.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            if (isServer) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'app.error.server_support_detail'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                  size: 14,
                  weight: FontWeight.w400,
                ),
              ),
            ],
            if (showRetry) ...[
              const SizedBox(height: AppSpacing.lg),
              ProfButton(
                label: 'app.retry'.tr(),
                fullWidth: true,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClassDropdown extends StatelessWidget {
  const _ClassDropdown({
    required this.classes,
    required this.value,
    required this.onChanged,
  });

  final List<ClassModel> classes;
  final String? value;
  final void Function(String?) onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value ?? '',
      decoration: InputDecoration(
        labelText: 'students.filter.by_class'.tr(),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
      ),
      items: [
        DropdownMenuItem<String>(
          value: '',
          child: Text('app.all'.tr()),
        ),
        ...classes.map(
          (c) => DropdownMenuItem<String>(
            value: c.id,
            child: Text(c.displayName),
          ),
        ),
      ],
      onChanged: (v) => onChanged((v == null || v.isEmpty) ? null : v),
    );
  }
}
