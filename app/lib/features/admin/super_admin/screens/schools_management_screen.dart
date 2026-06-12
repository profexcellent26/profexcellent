import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/admin/super_admin/data/models/school_overview_model.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';

class SchoolsManagementScreen extends StatefulWidget {
  const SchoolsManagementScreen({super.key});

  @override
  State<SchoolsManagementScreen> createState() =>
      _SchoolsManagementScreenState();
}

class _SchoolsManagementScreenState
    extends State<SchoolsManagementScreen> {
  String? _statusFilter;
  String _search = '';
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(refresh: true));
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool refresh = false}) {
    return context.read<SuperAdminProvider>().loadSchools(
          status: _statusFilter,
          search: _search.isEmpty ? null : _search,
          refresh: refresh,
        );
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 300) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SuperAdminProvider>();

    return Scaffold(
      appBar: AppBar(
          title: Text('super_admin.schools.title'.tr()),
          automaticallyImplyLeading: false),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
            child: ProfSearchBar(
              hint: 'super_admin.schools.title'.tr(),
              onChanged: (v) {
                _search = v;
                _load(refresh: true);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding:
                const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                null,
                'active',
                'trial',
                'suspended',
                'expired',
              ].map((s) {
                final label = s == null
                    ? 'app.all'.tr()
                    : 'subscription.status.$s'.tr();
                final selected = _statusFilter == s;
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _statusFilter = s);
                      _load(refresh: true);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: prov.state == SuperAdminUiState.loading &&
                    prov.schools.isEmpty
                ? const ProfSkeletonLoader()
                : prov.schools.isEmpty
                    ? ProfEmptyState(
                        icon: Icons.apartment,
                        title: 'super_admin.schools.title'.tr(),
                        subtitle: 'app.empty.subtitle'.tr(),
                      )
                    : RefreshIndicator(
                        onRefresh: () => _load(refresh: true),
                        child: ListView.separated(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          itemCount: prov.schools.length +
                              (prov.hasMoreSchools ? 1 : 0),
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (_, i) {
                            if (i == prov.schools.length) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            }
                            return _SchoolCard(
                              school: prov.schools[i],
                              onStatusChange: (status) =>
                                  _showStatusDialog(
                                      prov, prov.schools[i], status),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  void _showStatusDialog(SuperAdminProvider prov,
      SchoolOverviewModel school, String newStatus) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(newStatus == 'suspended'
            ? 'super_admin.schools.suspend'.tr()
            : 'super_admin.schools.activate'.tr()),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            labelText: 'super_admin.schools.suspend'.tr(),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('app.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await prov.updateSchoolStatus(
                  school.id, newStatus, ctrl.text);
              if (!mounted) return;
              ProfSnackbar.show(
                context,
                variant:
                    ok ? ProfSnackbarVariant.success : ProfSnackbarVariant.error,
                message: ok ? 'app.success'.tr() : 'app.error.generic'.tr(),
              );
            },
            child: Text('app.confirm'.tr()),
          ),
        ],
      ),
    );
  }
}

class _SchoolCard extends StatelessWidget {
  const _SchoolCard({
    required this.school,
    required this.onStatusChange,
  });
  final SchoolOverviewModel school;
  final void Function(String) onStatusChange;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    return ProfCard(
      variant: ProfCardVariant.elevated,
      onTap: () => context.push('/admin/platform/schools/${school.id}'),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor:
                school.planAccentColor.withValues(alpha: 0.15),
            child: Text(
              school.name.isNotEmpty
                  ? school.name.substring(0, 1).toUpperCase()
                  : '?',
              style: AppTextStyles.forLocale(
                context,
                color: school.planAccentColor,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  school.name,
                  style: AppTextStyles.forLocale(
                    context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 14,
                    weight: FontWeight.w700,
                  ),
                ),
                Row(
                  children: [
                    _Badge(
                        label: school.planName,
                        color: school.planAccentColor),
                    const SizedBox(width: 4),
                    _Badge(
                        label: school.status,
                        color: school.status == 'active'
                            ? AppColors.success
                            : school.status == 'trial'
                                ? AppColors.warning
                                : AppColors.error),
                  ],
                ),
                Text(
                  '${school.studentCount} él. · ${school.teacherCount} ens.',
                  style: AppTextStyles.forLocale(
                    context,
                    color: AppColors.outlineLight,
                    size: 12,
                    weight: FontWeight.w400,
                  ),
                ),
                if (school.subscriptionEnd != null)
                  Text(
                    fmt.format(school.subscriptionEnd!),
                    style: AppTextStyles.forLocale(
                      context,
                      color: school.expiryColor,
                      size: 12,
                      weight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'detail') {
                context.push('/admin/platform/schools/${school.id}');
              } else {
                onStatusChange(v);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'detail',
                child: Text('super_admin.schools.title'.tr()),
              ),
              if (school.status != 'suspended')
                PopupMenuItem(
                  value: 'suspended',
                  child: Text('super_admin.schools.suspend'.tr()),
                ),
              if (school.status == 'suspended')
                PopupMenuItem(
                  value: 'active',
                  child: Text('super_admin.schools.activate'.tr()),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        label,
        style: AppTextStyles.forLocale(
          context,
          color: color,
          size: 10,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}
