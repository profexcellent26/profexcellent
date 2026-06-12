class AiChatMessageModel {
  const AiChatMessageModel({
    required this.id,
    required this.role,
    required this.contentMarkdown,
    required this.createdAt,
  });

  final String id;
  final String role;
  final String contentMarkdown;
  final DateTime createdAt;

  bool get isUser => role == 'user';
  bool get isAssistant => role == 'assistant';

  factory AiChatMessageModel.fromJson(Map<String, dynamic> json) {
    return AiChatMessageModel(
      id: '${json['id'] ?? ''}',
      role: '${json['role'] ?? 'assistant'}',
      contentMarkdown: '${json['content_markdown'] ?? ''}',
      createdAt:
          DateTime.tryParse('${json['created_at'] ?? ''}') ?? DateTime.now(),
    );
  }
}
