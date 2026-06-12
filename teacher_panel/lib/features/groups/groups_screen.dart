import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/subject_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_drawer.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/group_icon.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/status_badge.dart';
import 'controllers/groups_controller.dart';
import 'new_group_drawer.dart';
import 'services/groups_service.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<GroupsController>(
      create: (_) => GroupsController(sl<GroupsService>())..loadData(),
      child: _GroupsView(),
    );
  }
}

class _GroupsView extends StatelessWidget {
  const _GroupsView();

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<GroupsController>();

    final totalStudents = ctrl.groups.fold<int>(
      0,
      (a, g) => a + (((g['students_count'] as num?) ?? 0).toInt()),
    );

    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeader(
            title: 'My groups',
            subtitle: ctrl.isLoading
                ? 'Loading…'
                : '${ctrl.groups.length} groups · $totalStudents students total',
            actions: [
              FilledButton.icon(
                onPressed: () => AppRightDrawer.open(
                  context,
                  NewGroupDrawer(
                    onCreated: () {
                      context.read<GroupsController>().loadData();
                    },
                  ),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('New group'),
              ),
            ],
          ),
          if (ctrl.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(ctrl.error!, style: TextStyle(color: AppColors.dangerFg, fontSize: 13)),
            ),
          const SizedBox(height: 20),
          if (ctrl.isLoading && ctrl.groups.isEmpty)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (ctrl.groups.isEmpty)
            Expanded(child: Center(child: Text('No groups yet.', style: AppTextStyles.muted(context))))
          else
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  final cross = c.maxWidth >= 1100 ? 2 : 1;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: ctrl.groups.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cross,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: 220,
                    ),
                    itemBuilder: (_, i) => _GroupCard(group: ctrl.groups[i]),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final Map<String, dynamic> group;

  @override
  Widget build(BuildContext context) {
    final name = (group['nom'] as String?) ?? '';
    final matiere = (group['matiere_nom'] as String?) ?? '';
    final niveau = (group['niveau_nom'] as String?) ?? '';
    final count = ((group['students_count'] as num?) ?? 0).toInt();
    final typeCours = (group['type_cours'] as String?) ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GroupIcon(
                label: name,
                glyph: SubjectIcons.glyphFor(matiere.isNotEmpty ? matiere : name),
                tintKey: matiere.isNotEmpty ? matiere : name,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w500, fontSize: 15)),
                    const SizedBox(height: 4),
                    StatusBadge(label: matiere.isNotEmpty ? matiere : 'Group', tone: BadgeTone.primary),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Plus',
                position: PopupMenuPosition.under,
                onSelected: (_) {},
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
                icon: const Icon(Icons.more_horiz, color: AppColors.textSecondary, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$count students · ${typeCours.isNotEmpty ? typeCours : '—'}${niveau.isNotEmpty ? ' · $niveau' : ''}',
            style: AppTextStyles.small(context),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Expanded(
            child: count > 0
                ? Text('$count student(s) in this group.', style: AppTextStyles.muted(context))
                : Text('No students assigned.', style: AppTextStyles.muted(context)),
          ),
          Row(
            children: [
              TextButton(onPressed: () {}, child: const Text('View students')),
              const SizedBox(width: 6),
              TextButton(onPressed: () {}, child: const Text('Add lesson')),
              const SizedBox(width: 6),
              TextButton(onPressed: () {}, child: const Text('Mark attendance')),
            ],
          ),
        ],
      ),
    );
  }
}
