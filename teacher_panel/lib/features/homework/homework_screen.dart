import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_drawer.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/group_icon.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/status_badge.dart';
import '../groups/services/groups_service.dart';
import 'assign_homework_drawer.dart';
import 'controllers/homework_list_controller.dart';
import 'services/homework_service.dart';

class HomeworkScreen extends StatelessWidget {
  const HomeworkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<HomeworkListController>(
      create: (_) => HomeworkListController(sl<HomeworkService>(), sl<GroupsService>())..loadData(),
      child: _HomeworkView(),
    );
  }
}

class _HomeworkView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<HomeworkListController>();

    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeader(
            title: 'Homework',
            actions: [
              FilledButton.icon(
                onPressed: () => AppRightDrawer.open(
                  context,
                  AssignHomeworkDrawer(onCreated: () => context.read<HomeworkListController>().loadData()),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Assign homework'),
              ),
            ],
          ),
          if (ctrl.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(ctrl.error!, style: TextStyle(color: AppColors.dangerFg, fontSize: 13)),
            ),
          const SizedBox(height: 20),
          if (ctrl.isLoading && ctrl.items.isEmpty)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (ctrl.items.isEmpty)
            Expanded(child: Center(child: Text('No homework yet.', style: AppTextStyles.muted(context))))
          else
            Expanded(
              child: ListView.separated(
                itemCount: ctrl.items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final h = ctrl.items[i];
                  final title = (h['title'] as String?) ?? '';
                  final gid = (h['groupe_id'] as num?)?.toInt();
                  final gname = ctrl.groupName(gid);
                  final due = (h['due_date'] as String?) ?? '—';
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppDecorations.card(),
                    child: Row(
                      children: [
                        GroupIcon(label: gname.isNotEmpty ? gname : title, icon: Icons.assignment_outlined, tintKey: gname),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w500, fontSize: 15)),
                              const SizedBox(height: 2),
                              Text('$gname · Due $due', style: AppTextStyles.muted(context)),
                            ],
                          ),
                        ),
                        const StatusBadge(label: 'Open', tone: BadgeTone.success, dot: true),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
