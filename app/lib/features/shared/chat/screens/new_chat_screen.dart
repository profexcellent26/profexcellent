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
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/chat/providers/chat_provider.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key});

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  String _roleFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ChatProvider>();
    final auth = context.watch<AuthProvider>().user;
    final schoolId = auth?.schoolId ?? '';

    final filtered = prov.searchResults.where((u) {
      if (_roleFilter == 'all') return true;
      return '${u['role']}'.toLowerCase() ==
          _roleFilter.toLowerCase();
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text('chat.new_chat'.tr())),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
            child: ProfSearchBar(
              hint: 'chat.search_placeholder'.tr(),
              onSearch: (q) => prov.searchUsers(q, schoolId),
              onChanged: (q) {
                if (q.length >= 2) {
                  prov.searchUsers(q, schoolId);
                }
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.xs),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ...[
                    ('all', 'app.all'.tr()),
                    ('teacher', 'roles.teacher'.tr()),
                    ('student', 'roles.student'.tr()),
                    ('parent', 'roles.parent'.tr()),
                  ].map((r) => Padding(
                        padding:
                            const EdgeInsets.only(right: AppSpacing.xs),
                        child: ProfChip(
                          label: r.$2,
                          variant: ProfChipVariant.filter,
                          selected: _roleFilter == r.$1,
                          onSelected: (_) =>
                              setState(() => _roleFilter = r.$1),
                        ),
                      )),
                ],
              ),
            ),
          ),
          // Class group section
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.xs),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.group_outlined,
                    color: AppColors.secondary),
                title: Text('chat.group.create'.tr()),
                subtitle: Text('chat.group.class_chat'.tr(),
                    style: const TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  if (auth != null && schoolId.isNotEmpty) {
                    prov.createGroupChat(
                        auth.classId ?? 'default', schoolId);
                  }
                },
              ),
            ),
          ),
          Expanded(
            child: prov.searchingUsers
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem)
                : filtered.isEmpty
                    ? ProfEmptyState(
                        icon: Icons.people_outline,
                        title: 'chat.empty.title'.tr(),
                        subtitle: 'chat.search_placeholder'.tr(),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final user = filtered[i];
                          final userId = '${user['id'] ?? user['user_id'] ?? ''}';
                          final name = '${user['name'] ?? ''}';
                          final role = '${user['role'] ?? ''}';
                          final online =
                              user['online'] == true;
                          return ListTile(
                            leading: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                ProfAvatar(
                                  imageUrl:
                                      user['avatar']?.toString(),
                                  initials: name.isNotEmpty
                                      ? name[0].toUpperCase()
                                      : '?',
                                  size: ProfAvatarSize.medium,
                                ),
                                if (online)
                                  PositionedDirectional(
                                    bottom: 0,
                                    end: 0,
                                    child: Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: AppColors.success,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Theme.of(ctx)
                                                .colorScheme
                                                .surface,
                                            width: 1.5),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            title: Text(name,
                                style: AppTextStyles.forLocale(
                                  ctx,
                                  size: 14,
                                  weight: FontWeight.w600,
                                  color: Theme.of(ctx)
                                      .colorScheme
                                      .onSurface,
                                )),
                            subtitle: Text(
                              'roles.$role'.tr(),
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primary),
                            ),
                            onTap: () async {
                              if (auth == null) return;
                              await prov.openOrCreateDirectChat(
                                  userId, schoolId);
                              if (ctx.mounted) {
                                ctx.pushReplacement(
                                    '/chat/${prov.activeChatId}');
                              }
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
