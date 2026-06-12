import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_drawer.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/screen_header.dart';
import '../groups/services/groups_service.dart';
import 'add_student_drawer.dart';
import 'controllers/students_controller.dart';
import 'services/students_service.dart';
import 'student_detail_drawer.dart';

class StudentsScreen extends StatelessWidget {
  const StudentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<StudentsController>(
      create: (_) => StudentsController(sl<StudentsService>())..load(),
      child: const _StudentsView(),
    );
  }
}

class _StudentsView extends StatefulWidget {
  const _StudentsView();

  @override
  State<_StudentsView> createState() => _StudentsViewState();
}

class _StudentsViewState extends State<_StudentsView> {
  final _searchCtrl = TextEditingController();
  Future<List<({int id, String name})>>? _groupOptionsFuture;

  @override
  void initState() {
    super.initState();
    _groupOptionsFuture = _loadGroupOptions();
  }

  Future<List<({int id, String name})>> _loadGroupOptions() async {
    try {
      final items = await sl<GroupsService>().list();
      return items
          .whereType<Map<String, dynamic>>()
          .map((g) => (id: ((g['id'] as num?) ?? 0).toInt(), name: (g['nom'] as String?) ?? ''))
          .where((g) => g.id > 0)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<StudentsController>();

    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeader(
            title: 'Students',
            actions: [
              SizedBox(
                width: 220,
                child: FutureBuilder<List<({int id, String name})>>(
                  future: _groupOptionsFuture,
                  builder: (context, snap) {
                    final groups = snap.data ?? const [];
                    return DropdownButtonFormField<int?>(
                      key: ValueKey(ctrl.groupFilter),
                      initialValue: ctrl.groupFilter,
                      decoration: const InputDecoration(labelText: 'Group', isDense: true),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('All groups')),
                        for (final g in groups)
                          DropdownMenuItem<int?>(
                            value: g.id,
                            child: Text(g.name, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: ctrl.setGroupFilter,
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 220,
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: ctrl.onSearchChanged,
                  decoration: const InputDecoration(
                    hintText: 'Search name or email',
                    prefixIcon: Icon(Icons.search, size: 18),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => _openAddStudent(context, ctrl),
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                label: const Text('Add student'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SummaryLine(ctrl: ctrl),
          const SizedBox(height: 16),
          Container(
            decoration: AppDecorations.card(),
            clipBehavior: Clip.antiAlias,
            child: _BodyState(ctrl: ctrl),
          ),
        ],
      ),
    );
  }

  Future<void> _openAddStudent(BuildContext context, StudentsController ctrl) async {
    final groups = await _groupOptionsFuture;
    if (!context.mounted) return;
    await AppRightDrawer.open(
      context,
      AddStudentDrawer(
        groupOptions: groups ?? const [],
        onCreated: () {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Student created — welcome email queued')),
          );
          ctrl.load();
        },
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.ctrl});
  final StudentsController ctrl;

  @override
  Widget build(BuildContext context) {
    if (ctrl.loading || ctrl.error != null) {
      return const SizedBox.shrink();
    }
    final groupCount = ctrl.distinctGroupIds.length;
    return Text(
      '${ctrl.items.length} students total across $groupCount groups',
      style: AppTextStyles.muted(context),
    );
  }
}

class _BodyState extends StatelessWidget {
  const _BodyState({required this.ctrl});
  final StudentsController ctrl;

  @override
  Widget build(BuildContext context) {
    if (ctrl.loading) return const _StudentsSkeleton();
    if (ctrl.error != null) return _ErrorState(error: ctrl.error!, onRetry: ctrl.load);
    if (ctrl.isEmpty) return const _EmptyState();
    return _StudentsTable(ctrl: ctrl);
  }
}

class _StudentsSkeleton extends StatelessWidget {
  const _StudentsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        6,
        (i) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const _Shimmer(width: 32, height: 32, radius: 16),
              const SizedBox(width: 12),
              const Expanded(child: _Shimmer(height: 14)),
              const SizedBox(width: 12),
              const SizedBox(width: 120, child: _Shimmer(height: 14)),
              const SizedBox(width: 12),
              const SizedBox(width: 80, child: _Shimmer(height: 14)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Shimmer extends StatefulWidget {
  const _Shimmer({this.width = double.infinity, this.height = 12, this.radius = 6});
  final double width;
  final double height;
  final double radius;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Color.lerp(AppColors.background, AppColors.border, _c.value),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: AppColors.dangerFg, size: 32),
          const SizedBox(height: 12),
          Text('Couldn\'t load students', style: AppTextStyles.sectionTitle(context)),
          const SizedBox(height: 8),
          Text(error.toString(), style: AppTextStyles.muted(context), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh, size: 16), label: const Text('Retry')),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(Icons.people_outline, size: 36, color: AppColors.textMuted),
          const SizedBox(height: 12),
          Text('No students yet', style: AppTextStyles.sectionTitle(context)),
          const SizedBox(height: 6),
          Text(
            'Add your first student or adjust filters to broaden the search.',
            style: AppTextStyles.muted(context),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _StudentsTable extends StatelessWidget {
  const _StudentsTable({required this.ctrl});
  final StudentsController ctrl;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final narrow = c.maxWidth < 900;
        if (narrow) {
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: ctrl.items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) => _StudentMobileTile(
              student: ctrl.items[i],
              onTap: () => AppRightDrawer.open(context, StudentDetailDrawer(student: ctrl.items[i])),
            ),
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: c.maxWidth),
            child: DataTable(
              headingRowColor: const WidgetStatePropertyAll(AppColors.background),
              columns: const [
                DataColumn(label: Text('Student')),
                DataColumn(label: Text('Group(s)')),
                DataColumn(label: Text('Email')),
                DataColumn(label: Text('Phone')),
                DataColumn(label: Text('Attendance')),
                DataColumn(label: Text('Avg grade')),
                DataColumn(label: Text('Actions')),
              ],
              rows: [
                for (final s in ctrl.items)
                  DataRow(
                    onSelectChanged: (_) => AppRightDrawer.open(context, StudentDetailDrawer(student: s)),
                    cells: [
                      DataCell(_StudentCell(name: s.fullName, initials: s.initials)),
                      DataCell(_GroupChips(groups: s.groups)),
                      DataCell(Text(s.email, style: AppTextStyles.small(context))),
                      DataCell(Text(s.phone, style: AppTextStyles.small(context))),
                      DataCell(Text(s.attendancePct == null ? '—' : '${s.attendancePct!.toStringAsFixed(0)}%')),
                      DataCell(Text(s.avgGrade == null ? '—' : s.avgGrade!.toStringAsFixed(1))),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              onPressed: () => AppRightDrawer.open(context, StudentDetailDrawer(student: s)),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18),
                              color: AppColors.dangerFg,
                              onPressed: () => _confirmRemove(context, ctrl, s),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmRemove(BuildContext context, StudentsController ctrl, StudentDto s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove from your groups?'),
        content: Text('${s.fullName} will be detached from your groups. The student account is kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ctrl.remove(s.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${s.fullName} removed')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Remove failed: $e')));
    }
  }
}

class _StudentCell extends StatelessWidget {
  const _StudentCell({required this.name, required this.initials});

  final String name;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: AppColors.primary.withValues(alpha: 0.2),
          child: Text(initials, style: AppTextStyles.small(context).copyWith(fontWeight: FontWeight.w600)),
        ),
        const SizedBox(width: 10),
        Flexible(child: Text(name, style: AppTextStyles.body(context))),
      ],
    );
  }
}

class _GroupChips extends StatelessWidget {
  const _GroupChips({required this.groups});

  final List<({int id, String name})> groups;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final g in groups)
          Chip(
            visualDensity: VisualDensity.compact,
            label: Text(g.name, style: AppTextStyles.small(context)),
            padding: EdgeInsets.zero,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
      ],
    );
  }
}

class _StudentMobileTile extends StatelessWidget {
  const _StudentMobileTile({required this.student, required this.onTap});

  final StudentDto student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: AppColors.primary.withValues(alpha: 0.2),
        child: Text(student.initials),
      ),
      title: Text(student.fullName),
      subtitle: Text(student.groups.map((g) => g.name).join(', '), maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (student.attendancePct != null) Text('${student.attendancePct!.toStringAsFixed(0)}%', style: AppTextStyles.small(context)),
          if (student.avgGrade != null) ...[
            const SizedBox(width: 8),
            Text(student.avgGrade!.toStringAsFixed(1), style: AppTextStyles.small(context)),
          ],
        ],
      ),
    );
  }
}
