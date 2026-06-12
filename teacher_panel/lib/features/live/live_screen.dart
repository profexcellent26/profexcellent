import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_drawer.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/group_icon.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/status_badge.dart';
import 'controllers/live_sessions_controller.dart';
import 'schedule_class_drawer.dart';
import 'services/live_service.dart';

class LiveScreen extends StatelessWidget {
  const LiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<LiveSessionsController>(
      create: (_) => LiveSessionsController(sl<LiveService>())..loadData(),
      child: _LiveView(),
    );
  }
}

class _LiveView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<LiveSessionsController>();

    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeader(
            title: 'Live classes',
            actions: [
              FilledButton.icon(
                onPressed: () => AppRightDrawer.open(
                  context,
                  ScheduleClassDrawer(onCreated: () => context.read<LiveSessionsController>().loadData()),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Schedule class'),
              ),
            ],
          ),
          if (ctrl.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(ctrl.error!, style: TextStyle(color: AppColors.dangerFg, fontSize: 13)),
            ),
          const SizedBox(height: 20),
          if (ctrl.isLoading && ctrl.sessions.isEmpty)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (ctrl.sessions.isEmpty)
            Expanded(child: Center(child: Text('No live sessions yet.', style: AppTextStyles.muted(context))))
          else
            Expanded(
              child: ListView.separated(
                itemCount: ctrl.sessions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final s = ctrl.sessions[i];
                  final id = ((s['id'] as num?) ?? 0).toInt();
                  final title = (s['title'] as String?) ?? '';
                  final starts = (s['starts_at'] as String?) ?? '';
                  final status = (s['status'] as String?)?.toLowerCase() ?? '';
                  final isLive = status == 'live';
                  final channel = (s['agora_channel'] as String?) ?? '';
                  final groupKey = channel.isNotEmpty ? channel : title;

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppDecorations.card(),
                    child: Row(
                      children: [
                        GroupIcon(label: title, icon: Icons.videocam_outlined, tintKey: groupKey, size: 44),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w500, fontSize: 15)),
                              const SizedBox(height: 4),
                              Text(starts, style: AppTextStyles.muted(context)),
                              const SizedBox(height: 8),
                              StatusBadge(
                                label: status.isEmpty ? '—' : status,
                                tone: isLive ? BadgeTone.danger : BadgeTone.primary,
                                dot: isLive,
                              ),
                            ],
                          ),
                        ),
                        if (isLive && id > 0)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: AppColors.dangerFg, foregroundColor: Colors.white),
                            onPressed: () => context.go('/live/workspace/$id'),
                            icon: const Icon(Icons.videocam, size: 16),
                            label: const Text('Join now'),
                          )
                        else if (id > 0)
                          OutlinedButton(
                            onPressed: () => context.go('/live/workspace/$id'),
                            child: const Text('Open workspace'),
                          ),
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
