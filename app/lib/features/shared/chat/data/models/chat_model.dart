import 'package:flutter/foundation.dart';

@immutable
class ChatModel {
  const ChatModel({
    required this.chatId,
    required this.type,
    required this.schoolId,
    required this.participantIds,
    this.lastMessage,
    this.lastMessageAt,
    this.lastSenderId,
    this.unreadCount = const {},
    this.createdAt,
    this.name,
  });

  final String chatId;
  final String type; // direct | group
  final String schoolId;
  final List<String> participantIds;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final String? lastSenderId;
  final Map<String, int> unreadCount;
  final DateTime? createdAt;
  final String? name;

  int getUnreadFor(String userId) => unreadCount[userId] ?? 0;

  factory ChatModel.fromSnapshot(String chatId, Map<dynamic, dynamic> meta) {
    final participants = <String>[];
    if (meta['participants'] is Map) {
      for (final k in (meta['participants'] as Map).keys) {
        participants.add('$k');
      }
    }

    final rawUnread = meta['unread_count'];
    final unread = <String, int>{};
    if (rawUnread is Map) {
      for (final e in rawUnread.entries) {
        unread['${e.key}'] = (e.value as num?)?.toInt() ?? 0;
      }
    }

    return ChatModel(
      chatId: chatId,
      type: '${meta['type'] ?? 'direct'}',
      schoolId: '${meta['school_id'] ?? ''}',
      participantIds: participants,
      lastMessage: meta['last_message']?.toString(),
      lastMessageAt: meta['last_message_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              (meta['last_message_at'] as num).toInt())
          : null,
      lastSenderId: meta['last_sender_id']?.toString(),
      unreadCount: unread,
      createdAt: meta['created_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              (meta['created_at'] as num).toInt())
          : null,
    );
  }
}
