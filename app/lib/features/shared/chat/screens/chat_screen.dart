import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/chat/data/models/message_model.dart';
import 'package:profexcellent/features/shared/chat/providers/chat_provider.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.chatId});
  final String chatId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _showScrollToBottom = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _textCtrl.addListener(() {
      final has = _textCtrl.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<ChatProvider>();
      prov.openChat(widget.chatId);
    });
  }

  void _onScroll() {
    final offset = _scrollCtrl.hasClients
        ? _scrollCtrl.position.pixels
        : 0.0;
    final show = offset > 200;
    if (show != _showScrollToBottom) {
      setState(() => _showScrollToBottom = show);
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final xFile =
        await picker.pickImage(source: ImageSource.gallery);
    if (xFile == null) return;
    // Upload logic would go here; for now send placeholder
    await context
        .read<ChatProvider>()
        .sendImage(xFile.path, xFile.name);
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ChatProvider>();
    final auth = context.watch<AuthProvider>().user;
    final currentUserId = auth?.id ?? '';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            ProfAvatar(
              initials: widget.chatId[0].toUpperCase(),
              size: ProfAvatarSize.small,
            ),
            const SizedBox(width: AppSpacing.xs),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.chatId,
                  style: AppTextStyles.forLocale(
                    context,
                    size: 14,
                    weight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Text(
                  'chat.online'.tr(),
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.success),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.videocam_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: prov.isLoading && prov.activeMessages.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primary))
                : prov.activeMessages.isEmpty
                    ? Center(
                        child: Text(
                          'chat.empty.subtitle'.tr(),
                          style: const TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollCtrl,
                        reverse: true,
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.sm),
                        itemCount: prov.activeMessages.length,
                        itemBuilder: (ctx, i) {
                          // Reversed index
                          final idx =
                              prov.activeMessages.length - 1 - i;
                          final msg = prov.activeMessages[idx];
                          final prev = idx > 0
                              ? prov.activeMessages[idx - 1]
                              : null;
                          final showDate = prev == null ||
                              !_sameDay(prev.createdAt,
                                  msg.createdAt);
                          return Column(
                            children: [
                              if (showDate)
                                _DateSeparator(
                                    date: msg.createdAt),
                              _MessageBubble(
                                message: msg,
                                isMe:
                                    msg.isMine(currentUserId),
                                currentUserId: currentUserId,
                                onLongPress: () =>
                                    _showMessageActions(
                                        ctx, msg, currentUserId, prov),
                              ),
                            ],
                          );
                        },
                      ),
          ),
          if (_showScrollToBottom)
            Align(
              alignment: AlignmentDirectional.bottomEnd,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: FloatingActionButton.small(
                  heroTag: 'scroll_btn',
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  onPressed: _scrollToBottom,
                  child: const Icon(Icons.arrow_downward),
                ),
              ),
            ),
          _InputRow(
            controller: _textCtrl,
            hasText: _hasText,
            isSending: prov.isSending,
            onSend: () async {
              final text = _textCtrl.text.trim();
              _textCtrl.clear();
              await prov.sendText(text);
              _scrollToBottom();
            },
            onAttach: _pickImage,
          ),
        ],
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _showMessageActions(
    BuildContext ctx,
    MessageModel msg,
    String currentUserId,
    ChatProvider prov,
  ) {
    if (msg.deleted) return;
    showModalBottomSheet(
      context: ctx,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: Text('chat.message.copy'.tr()),
              onTap: () {
                Clipboard.setData(
                    ClipboardData(text: msg.content));
                Navigator.pop(ctx);
              },
            ),
            if (msg.isMine(currentUserId))
              ListTile(
                leading: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error),
                title: Text('chat.message.delete'.tr(),
                    style:
                        const TextStyle(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(ctx);
                  prov.deleteMessage(
                      widget.chatId, msg.messageId);
                },
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Message Bubble
// ─────────────────────────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.currentUserId,
    required this.onLongPress,
  });

  final MessageModel message;
  final bool isMe;
  final String currentUserId;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    if (message.deleted) {
      return Align(
        alignment:
            isMe ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text(
            'chat.message.deleted'.tr(),
            style: TextStyle(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: Colors.grey.shade400,
            ),
          ),
        ),
      );
    }

    final bubbleColor = isMe
        ? AppColors.primary
        : Theme.of(context).colorScheme.surfaceContainerHighest;
    final textColor = isMe
        ? Colors.white
        : Theme.of(context).colorScheme.onSurface;
    final radius = isMe
        ? const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(4),
          )
        : const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(18),
          );

    Widget content;
    if (message.type == 'image' && message.fileUrl != null) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          message.fileUrl!,
          width: 180,
          height: 160,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.broken_image_outlined, size: 40),
        ),
      );
    } else if (message.type == 'file' && message.fileName != null) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.attach_file,
              color: isMe ? Colors.white70 : AppColors.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              message.fileName!,
              style: TextStyle(color: textColor, fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.download_outlined,
              color: isMe ? Colors.white70 : AppColors.primary,
              size: 18),
        ],
      );
    } else {
      content = Text(
        message.content,
        style: TextStyle(color: textColor, fontSize: 14),
      );
    }

    final isRead = message.readBy.length > 1;
    final timeStr =
        DateFormat('HH:mm').format(message.createdAt);

    return GestureDetector(
      onLongPress: onLongPress,
      child: Align(
        alignment:
            isMe ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.72,
            ),
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: radius,
            ),
            child: Column(
              crossAxisAlignment: isMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                content,
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeStr,
                      style: TextStyle(
                        fontSize: 9,
                        color: isMe
                            ? Colors.white60
                            : Colors.grey.shade400,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 3),
                      Icon(
                        isRead
                            ? Icons.done_all
                            : Icons.done,
                        size: 13,
                        color: isRead
                            ? Colors.lightBlueAccent
                            : Colors.white60,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Date separator
// ─────────────────────────────────────────────────────────────────────────────

class _DateSeparator extends StatelessWidget {
  const _DateSeparator({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final label = _label(date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
              child: Divider(
                  color: Colors.grey.withValues(alpha: 0.3))),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm),
            child: Text(
              label,
              style: const TextStyle(
                  fontSize: 11, color: Colors.grey),
            ),
          ),
          Expanded(
              child: Divider(
                  color: Colors.grey.withValues(alpha: 0.3))),
        ],
      ),
    );
  }

  String _label(DateTime d) {
    final now = DateTime.now();
    if (d.year == now.year &&
        d.month == now.month &&
        d.day == now.day) return 'Aujourd\'hui';
    final yesterday = now.subtract(const Duration(days: 1));
    if (d.year == yesterday.year &&
        d.month == yesterday.month &&
        d.day == yesterday.day) return 'Hier';
    return DateFormat('dd MMM yyyy').format(d);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Input row
// ─────────────────────────────────────────────────────────────────────────────

class _InputRow extends StatelessWidget {
  const _InputRow({
    required this.controller,
    required this.hasText,
    required this.isSending,
    required this.onSend,
    required this.onAttach,
  });

  final TextEditingController controller;
  final bool hasText;
  final bool isSending;
  final VoidCallback onSend;
  final VoidCallback onAttach;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: scheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 6,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.attach_file),
              color: Colors.grey,
              onPressed: onAttach,
            ),
            Expanded(
              child: TextField(
                controller: controller,
                maxLines: 4,
                minLines: 1,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: 'chat.input.placeholder'.tr(),
                  hintStyle:
                      const TextStyle(color: Colors.grey),
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: scheme.surfaceContainerHighest,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            AnimatedScale(
              scale: hasText ? 1.0 : 0.8,
              duration: const Duration(milliseconds: 150),
              child: isSending
                  ? const SizedBox(
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(
                          color: AppColors.primary,
                          strokeWidth: 2))
                  : GestureDetector(
                      onTap: hasText ? onSend : null,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: hasText
                              ? AppColors.primary
                              : Colors.grey.withValues(alpha: 0.3),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.send,
                            color: Colors.white, size: 20),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
