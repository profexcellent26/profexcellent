import 'package:flutter/foundation.dart';

@immutable
class MessageModel {
  const MessageModel({
    required this.messageId,
    required this.senderId,
    this.senderName = '',
    this.senderAvatar,
    required this.content,
    this.type = 'text',
    this.fileUrl,
    this.fileName,
    this.readBy = const {},
    required this.createdAt,
    this.deleted = false,
  });

  final String messageId;
  final String senderId;
  final String senderName;
  final String? senderAvatar;
  final String content;
  final String type; // text | image | file
  final String? fileUrl;
  final String? fileName;
  final Map<String, int> readBy; // userId → timestamp
  final DateTime createdAt;
  final bool deleted;

  bool isReadBy(String userId) => readBy.containsKey(userId);

  bool isMine(String currentUserId) => senderId == currentUserId;

  factory MessageModel.fromSnapshot(
      String messageId, Map<dynamic, dynamic> data) {
    final rawRead = data['read_by'];
    final readByMap = <String, int>{};
    if (rawRead is Map) {
      for (final e in rawRead.entries) {
        readByMap['${e.key}'] = (e.value as num?)?.toInt() ?? 0;
      }
    }

    return MessageModel(
      messageId: messageId,
      senderId: '${data['sender_id'] ?? ''}',
      senderName: '${data['sender_name'] ?? ''}',
      senderAvatar: data['sender_avatar']?.toString(),
      content: '${data['content'] ?? ''}',
      type: '${data['type'] ?? 'text'}',
      fileUrl: data['file_url']?.toString(),
      fileName: data['file_name']?.toString(),
      readBy: readByMap,
      createdAt: data['created_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              (data['created_at'] as num).toInt())
          : DateTime.now(),
      deleted: data['deleted'] == true,
    );
  }
}
