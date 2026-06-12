import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/chat/data/models/chat_model.dart';
import 'package:profexcellent/features/shared/chat/providers/chat_provider.dart';

class ChatsListScreen extends StatefulWidget {
  const ChatsListScreen({super.key});

  @override
  State<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends State<ChatsListScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ChatProvider>();
    final auth = context.watch<AuthProvider>().user;
    final filtered = prov.chats
        .where((c) =>
            _query.isEmpty ||
            (c.lastMessage ?? '')
                .toLowerCase()
                .contains(_query.toLowerCase()) ||
            c.chatId
                .toLowerCase()
                .contains(_query.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text('chat.title'.tr())),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/chat/new'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.edit_outlined),
        label: Text('chat.new_chat'.tr()),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
            child: ProfSearchBar(
              hint: 'chat.search_placeholder'.tr(),
              onSearch: (q) => setState(() => _query = q),
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          Expanded(
            child: prov.isLoading && prov.chats.isEmpty
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem)
                : filtered.isEmpty
                    ? ProfEmptyState(
                        icon: Icons.chat_bubble_outline,
                        title: 'chat.empty.title'.tr(),
                        subtitle: 'chat.empty.subtitle'.tr(),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1),
                        itemBuilder: (ctx, i) => _ChatTile(
                          chat: filtered[i],
                          currentUserId: auth?.id ?? '',
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({required this.chat, required this.currentUserId});
  final ChatModel chat;
  final String currentUserId;

  String _relativeTime(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'chat.now'.tr();
    if (diff.inHours < 1) {
      return '${diff.inMinutes} ${'chat.min_ago'.tr()}';
    }
    if (diff.inDays < 1) {
      return '${diff.inHours} ${'chat.h_ago'.tr()}';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays} ${'chat.d_ago'.tr()}';
    }
    return DateFormat('dd/MM').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final unread = chat.getUnreadFor(currentUserId);
    final hasUnread = unread > 0;
    final otherName = chat.type == 'direct'
        ? chat.chatId.split('_').firstWhere(
            (p) => p != currentUserId,
            orElse: () => chat.chatId)
        : 'chat.group.class_chat'.tr();

    return Dismissible(
      key: ValueKey(chat.chatId),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.error,
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss: (_) async => false,
      child: ListTile(
        onTap: () {
          context.read<ChatProvider>().openChat(chat.chatId);
          context.push('/chat/${chat.chatId}');
        },
        leading: Stack(
          clipBehavior: Clip.none,
          children: [
            ProfAvatar(
              initials: otherName.isNotEmpty
                  ? otherName[0].toUpperCase()
                  : '?',
              size: ProfAvatarSize.medium,
            ),
            if (chat.type == 'direct')
              PositionedDirectional(
                bottom: 0,
                end: 0,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Theme.of(context).colorScheme.surface,
                        width: 1.5),
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          otherName,
          style: AppTextStyles.forLocale(
            context,
            size: 14,
            weight: hasUnread ? FontWeight.w800 : FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          chat.lastMessage ?? '',
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade500,
            fontStyle: chat.lastMessage == null
                ? FontStyle.italic
                : FontStyle.normal,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _relativeTime(chat.lastMessageAt),
              style: TextStyle(
                fontSize: 11,
                color: hasUnread
                    ? AppColors.primary
                    : Colors.grey.shade400,
              ),
            ),
            if (hasUnread) ...[
              const SizedBox(height: 4),
              Container(
                constraints:
                    const BoxConstraints(minWidth: 18),
                padding: const EdgeInsets.symmetric(
                    horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '$unread',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
