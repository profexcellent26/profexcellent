import 'package:flutter/foundation.dart';

@immutable
class ChatParticipantModel {
  const ChatParticipantModel({
    required this.userId,
    required this.name,
    this.avatar,
    this.role = '',
    this.isOnline = false,
    this.lastSeen,
  });

  final String userId;
  final String name;
  final String? avatar;
  final String role;
  final bool isOnline;
  final DateTime? lastSeen;

  factory ChatParticipantModel.fromJson(Map<String, dynamic> json) {
    return ChatParticipantModel(
      userId: '${json['id'] ?? json['user_id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      avatar: json['avatar']?.toString(),
      role: '${json['role'] ?? ''}',
      isOnline: json['online'] == true || json['is_online'] == true,
      lastSeen: json['last_seen'] != null
          ? DateTime.tryParse(json['last_seen'].toString())
          : null,
    );
  }

  factory ChatParticipantModel.fromPresence(
    String userId,
    Map<dynamic, dynamic> data, {
    String name = '',
    String? avatar,
    String role = '',
  }) {
    return ChatParticipantModel(
      userId: userId,
      name: name,
      avatar: avatar,
      role: role,
      isOnline: data['online'] == true,
      lastSeen: data['last_seen'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              (data['last_seen'] as num).toInt())
          : null,
    );
  }
}
