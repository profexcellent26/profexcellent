import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_chip.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/teachers/data/models/teacher_profile_model.dart';
import 'package:profexcellent/features/shared/teachers/providers/teacher_provider.dart';

class TeachersListScreen extends StatefulWidget {
  const TeachersListScreen({super.key});

  @override
  State<TeachersListScreen> createState() => _TeachersListScreenState();
}

class _TeachersListScreenState extends State<TeachersListScreen> {
  final _scroll = ScrollController();
  String _query = '';
  String? _status;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TeacherProvider>().loadTeachers();
    });
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
      context.read<TeacherProvider>().loadMore();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TeacherProvider>();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => context.push('/school-admin/teachers/new'),
        child: const Icon(Icons.person_add_alt_1),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => prov.loadTeachers(
          search: _query.isEmpty ? null : _query,
          status: _status,
        ),
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              sliver: SliverToBoxAdapter(
                child: ProfSearchBar(
                  hint: 'teachers.search'.tr(),
                  onSearch: (q) {
                    _query = q;
                    prov.loadTeachers(
                      search: q.isEmpty ? null : q,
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
                      _filterChip(
                        label: 'teachers.filter.all'.tr(),
                        selected: _status == null,
                        onTap: () {
                          setState(() => _status = null);
                          prov.loadTeachers(
                              search: _query.isEmpty ? null : _query);
                        },
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _filterChip(
                        label: 'teachers.filter.active'.tr(),
                        selected: _status == 'active',
                        onTap: () {
                          setState(() => _status = 'active');
                          prov.loadTeachers(
                            search: _query.isEmpty ? null : _query,
                            status: 'active',
                          );
                        },
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _filterChip(
                        label: 'teachers.filter.on_leave'.tr(),
                        selected: _status == 'on_leave',
                        onTap: () {
                          setState(() => _status = 'on_leave');
                          prov.loadTeachers(
                            search: _query.isEmpty ? null : _query,
                            status: 'on_leave',
                          );
                        },
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _filterChip(
                        label: 'teachers.filter.inactive'.tr(),
                        selected: _status == 'inactive',
                        onTap: () {
                          setState(() => _status = 'inactive');
                          prov.loadTeachers(
                            search: _query.isEmpty ? null : _query,
                            status: 'inactive',
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (prov.state == TeacherUiState.loading && prov.teachers.isEmpty)
              const SliverFillRemaining(
                child: ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem),
              )
            else if (prov.state == TeacherUiState.error)
              SliverFillRemaining(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          (prov.errorKey ?? 'app.error.generic').tr(),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.forLocale(
                            context,
                            color: AppColors.error,
                            size: 15,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextButton(
                          onPressed: () => prov.loadTeachers(
                            search: _query.isEmpty ? null : _query,
                            status: _status,
                          ),
                          child: Text('app.retry'.tr()),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (prov.state == TeacherUiState.empty ||
                prov.teachers.isEmpty)
              SliverFillRemaining(
                child: ProfEmptyState(
                  icon: Icons.school_outlined,
                  title: 'teachers.empty.title'.tr(),
                  subtitle: 'teachers.empty.subtitle'.tr(),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.md),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      if (i >= prov.teachers.length) {
                        if (prov.loadingMore) {
                          return const Padding(
                            padding: EdgeInsets.all(AppSpacing.md),
                            child: Center(
                              child: CircularProgressIndicator(
                                  color: AppColors.primary),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }
                      final t = prov.teachers[i];
                      return Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _TeacherCard(teacher: t),
                      );
                    },
                    childCount:
                        prov.teachers.length + (prov.loadingMore ? 1 : 0),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ProfChip(
      label: label,
      variant: ProfChipVariant.filter,
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _TeacherCard extends StatelessWidget {
  const _TeacherCard({required this.teacher});
  final TeacherProfileModel teacher;

  @override
  Widget build(BuildContext context) {
    final statusDot = switch (teacher.status) {
      'inactive' => ProfAvatarStatus.busy,
      'on_leave' => ProfAvatarStatus.offline,
      _ => ProfAvatarStatus.online,
    };
    final initials = teacher.fullName.isNotEmpty
        ? teacher.fullName
            .split(' ')
            .map((e) => e.isNotEmpty ? e[0] : '')
            .take(2)
            .join()
            .toUpperCase()
        : '?';

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.medium),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        onTap: () =>
            context.push('/school-admin/teachers/${teacher.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfAvatar(
                imageUrl: teacher.photoUrl,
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
                            teacher.fullName,
                            style: AppTextStyles.forLocale(
                              context,
                              color:
                                  Theme.of(context).colorScheme.onSurface,
                              size: 16,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _ContractBadge(contractType: teacher.contractType),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      teacher.employeeId,
                      style: AppTextStyles.forLocale(
                        context,
                        color: AppColors.primary,
                        size: 12,
                        weight: FontWeight.w600,
                      ),
                    ),
                    if (teacher.specialization != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        teacher.specialization!,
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
                    if (teacher.subjectNames.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xxs,
                        children: teacher.subjectNames
                            .take(3)
                            .toList()
                            .asMap()
                            .entries
                            .map((entry) {
                          final colorHex = entry.key <
                                  teacher.subjectColors.length
                              ? teacher.subjectColors[entry.key]
                              : '#4F46E5';
                          final color = _hexColor(colorHex);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.small),
                            ),
                            child: Text(
                              entry.value,
                              style: AppTextStyles.forLocale(
                                context,
                                color: color,
                                size: 11,
                                weight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    if (teacher.avgRating != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      _StarRating(rating: teacher.avgRating!),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _hexColor(String hex) {
    try {
      final h = hex.replaceAll('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }
}

class _ContractBadge extends StatelessWidget {
  const _ContractBadge({required this.contractType});
  final String contractType;

  @override
  Widget build(BuildContext context) {
    final label = switch (contractType) {
      'part_time' => 'teachers.contract.part_time'.tr(),
      'contract' => 'teachers.contract.contract'.tr(),
      _ => 'teachers.contract.permanent'.tr(),
    };
    final color = switch (contractType) {
      'part_time' => AppColors.warning,
      'contract' => AppColors.secondary,
      _ => AppColors.success,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.small),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: AppTextStyles.forLocale(
          context,
          color: color,
          size: 11,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StarRating extends StatelessWidget {
  const _StarRating({required this.rating});
  final double rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < rating.floor();
        final half = !filled && i < rating;
        return Icon(
          half ? Icons.star_half : (filled ? Icons.star : Icons.star_border),
          size: 14,
          color: AppColors.warning,
        );
      }),
    );
  }
}
