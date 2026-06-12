class LiveChatMessage {
  LiveChatMessage({
    required this.id,
    required this.userId,
    required this.username,
    required this.avatar,
    required this.message,
    required this.timestamp,
    required this.role,
  });

  final String id;
  final int userId;
  final String username;
  final String avatar;
  final String message;
  final int timestamp;
  final String role;

  factory LiveChatMessage.fromMap(Map<String, dynamic> map) {
    return LiveChatMessage(
      id: '${map['id'] ?? ''}',
      userId: (map['user_id'] as num?)?.toInt() ?? 0,
      username: '${map['username'] ?? ''}',
      avatar: '${map['avatar'] ?? ''}',
      message: '${map['message'] ?? ''}',
      timestamp: (map['timestamp'] as num?)?.toInt() ?? 0,
      role: '${map['role'] ?? 'student'}',
    );
  }
}
