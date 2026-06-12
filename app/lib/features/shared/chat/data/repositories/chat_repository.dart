import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:profexcellent/features/shared/chat/data/models/chat_model.dart';
import 'package:profexcellent/features/shared/chat/data/models/message_model.dart';

class ChatRepository {
  ChatRepository() {
    if (!kIsWeb) {
      FirebaseDatabase.instance.setPersistenceEnabled(true);
    }
  }

  FirebaseDatabase get _db => FirebaseDatabase.instance;

  // ── Chat list ─────────────────────────────────────────────────────────────────

  Stream<List<ChatModel>> getUserChats(
      String userId, String schoolId) {
    final userChatsRef = _db.ref('user_chats/$userId');

    return userChatsRef.onValue.asyncMap((event) async {
      if (!event.snapshot.exists || event.snapshot.value == null) {
        return <ChatModel>[];
      }

      final chatIds = <String>[];
      final raw = event.snapshot.value;
      if (raw is Map) {
        for (final key in raw.keys) {
          chatIds.add('$key');
        }
      }

      final chats = <ChatModel>[];
      for (final chatId in chatIds) {
        final snap =
            await _db.ref('chats/$chatId/metadata').get();
        if (snap.exists && snap.value is Map) {
          final meta = snap.value as Map;
          if ('${meta['school_id']}' == schoolId) {
            chats.add(ChatModel.fromSnapshot(chatId, meta));
          }
        }
      }

      chats.sort((a, b) {
        final ta = a.lastMessageAt?.millisecondsSinceEpoch ?? 0;
        final tb = b.lastMessageAt?.millisecondsSinceEpoch ?? 0;
        return tb.compareTo(ta);
      });

      return chats;
    });
  }

  // ── Messages ──────────────────────────────────────────────────────────────────

  Stream<List<MessageModel>> getMessages(String chatId) {
    return _db
        .ref('chats/$chatId/messages')
        .orderByChild('created_at')
        .onValue
        .map((event) {
      if (!event.snapshot.exists || event.snapshot.value == null) {
        return <MessageModel>[];
      }
      final messages = <MessageModel>[];
      final raw = event.snapshot.value;
      if (raw is Map) {
        for (final entry in raw.entries) {
          final data = entry.value;
          if (data is Map) {
            messages.add(
              MessageModel.fromSnapshot(
                  '${entry.key}', Map<dynamic, dynamic>.from(data)),
            );
          }
        }
      }
      // Newest last (for reversed ListView)
      messages.sort(
          (a, b) => a.createdAt.compareTo(b.createdAt));
      return messages;
    });
  }

  // ── Create / get chats ────────────────────────────────────────────────────────

  Future<String> getOrCreateDirectChat(
    String userId1,
    String userId2,
    String schoolId,
  ) async {
    final sorted = [userId1, userId2]..sort();
    final chatId = '${sorted[0]}_${sorted[1]}_$schoolId';

    final snap =
        await _db.ref('chats/$chatId/metadata').get();
    if (!snap.exists) {
      final now = DateTime.now().millisecondsSinceEpoch;
      await _db.ref('chats/$chatId/metadata').set({
        'type': 'direct',
        'school_id': schoolId,
        'created_at': now,
        'participants': {userId1: true, userId2: true},
        'last_message': '',
        'last_message_at': now,
        'last_sender_id': '',
        'unread_count': {userId1: 0, userId2: 0},
      });
      await _db.ref('user_chats/$userId1/$chatId').set(true);
      await _db.ref('user_chats/$userId2/$chatId').set(true);
    }
    return chatId;
  }

  Future<String> getOrCreateGroupChat(
    String classId,
    String schoolId,
    List<String> participantIds,
  ) async {
    final chatId = 'group_${classId}_$schoolId';

    final snap =
        await _db.ref('chats/$chatId/metadata').get();
    if (!snap.exists) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final participants = <String, bool>{
        for (final id in participantIds) id: true
      };
      final unread = <String, int>{
        for (final id in participantIds) id: 0
      };
      await _db.ref('chats/$chatId/metadata').set({
        'type': 'group',
        'school_id': schoolId,
        'created_at': now,
        'participants': participants,
        'last_message': '',
        'last_message_at': now,
        'last_sender_id': '',
        'unread_count': unread,
      });
      for (final id in participantIds) {
        await _db.ref('user_chats/$id/$chatId').set(true);
      }
    }
    return chatId;
  }

  // ── Send message ──────────────────────────────────────────────────────────────

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    String? senderAvatar,
    required String content,
    String type = 'text',
    String? fileUrl,
    String? fileName,
  }) async {
    final messagesRef = _db.ref('chats/$chatId/messages');
    final newRef = messagesRef.push();
    final now = DateTime.now().millisecondsSinceEpoch;

    await newRef.set({
      'sender_id': senderId,
      'sender_name': senderName,
      'sender_avatar': senderAvatar ?? '',
      'content': content,
      'type': type,
      'file_url': fileUrl,
      'file_name': fileName,
      'read_by': {senderId: now},
      'created_at': now,
      'deleted': false,
    });

    // Update metadata
    final metaRef = _db.ref('chats/$chatId/metadata');
    final metaSnap = await metaRef.get();
    final meta = metaSnap.value;
    final updates = <String, dynamic>{
      'last_message': type == 'text' ? content : '📎 $fileName',
      'last_message_at': now,
      'last_sender_id': senderId,
    };

    // Increment unread for all other participants
    if (meta is Map && meta['participants'] is Map) {
      for (final uid in (meta['participants'] as Map).keys) {
        final uidStr = '$uid';
        if (uidStr != senderId) {
          final current =
              (meta['unread_count'] is Map)
                  ? ((meta['unread_count'] as Map)[uid] as num?)
                          ?.toInt() ??
                      0
                  : 0;
          updates['unread_count/$uidStr'] = current + 1;
        }
      }
    }
    await metaRef.update(updates);
  }

  // ── Mark read ─────────────────────────────────────────────────────────────────

  Future<void> markMessagesRead(String chatId, String userId) async {
    final snap =
        await _db.ref('chats/$chatId/messages').get();
    if (!snap.exists || snap.value is! Map) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = <String, dynamic>{};
    for (final entry in (snap.value as Map).entries) {
      final msgData = entry.value;
      if (msgData is Map &&
          msgData['sender_id'] != userId &&
          (msgData['read_by'] is! Map ||
              !(msgData['read_by'] as Map).containsKey(userId))) {
        batch['chats/$chatId/messages/${entry.key}/read_by/$userId'] = now;
      }
    }
    if (batch.isNotEmpty) {
      await _db.ref().update(batch);
    }

    // Reset unread count
    await _db
        .ref('chats/$chatId/metadata/unread_count/$userId')
        .set(0);
  }

  // ── Delete message ────────────────────────────────────────────────────────────

  Future<void> deleteMessage(String chatId, String messageId) async {
    await _db
        .ref('chats/$chatId/messages/$messageId')
        .update({'deleted': true, 'content': ''});
  }

  // ── Unread count stream ───────────────────────────────────────────────────────

  Stream<int> getTotalUnreadCount(String userId, String schoolId) {
    return _db
        .ref('user_chats/$userId')
        .onValue
        .asyncMap((event) async {
      if (!event.snapshot.exists || event.snapshot.value == null) {
        return 0;
      }

      int total = 0;
      final raw = event.snapshot.value;
      if (raw is Map) {
        for (final chatId in raw.keys) {
          final snap = await _db
              .ref('chats/$chatId/metadata/unread_count/$userId')
              .get();
          if (snap.exists) {
            total += (snap.value as num?)?.toInt() ?? 0;
          }
        }
      }
      return total;
    });
  }

  // ── Online presence ───────────────────────────────────────────────────────────

  Future<void> setOnlineStatus(String userId, bool isOnline) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (isOnline) {
      await _db.ref('presence/$userId').set({
        'online': true,
        'last_seen': now,
      });
      await _db.ref('presence/$userId').onDisconnect().update({
        'online': false,
        'last_seen': ServerValue.timestamp,
      });
    } else {
      await _db.ref('presence/$userId').update({
        'online': false,
        'last_seen': now,
      });
    }
  }

  Stream<bool> getUserOnlineStatus(String userId) {
    return _db.ref('presence/$userId/online').onValue.map(
          (e) => e.snapshot.value == true,
        );
  }
}
