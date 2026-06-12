import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/student/services/student_messages_service.dart';

/// DM threads + unread total for centre élève.
class StudentMessagesController extends ChangeNotifier {
  StudentMessagesController(this._service);

  final StudentMessagesService _service;

  List<Map<String, dynamic>> conversations = [];
  List<Map<String, dynamic>> threadMessages = [];
  Map<String, dynamic>? activeConversationMeta;
  int? activeConversationId;

  bool isLoading = false;
  bool isThreadLoading = false;
  Object? error;

  int get totalUnread => conversations.fold<int>(
        0,
        (sum, c) =>
            sum +
            (int.tryParse('${c['unread_count'] ?? 0}'.trim()) ?? 0),
      );

  Future<void> loadConversations() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      conversations = await _service.getConversations();
      error = null;
    } catch (e) {
      error = e;
      conversations = [];
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    try {
      conversations = await _service.getConversations();
      error = null;
    } catch (e) {
      error = e;
    }
    notifyListeners();
  }

  Future<void> loadThread(int conversationId) async {
    activeConversationId = conversationId;
    isThreadLoading = true;
    threadMessages = [];
    activeConversationMeta = null;
    notifyListeners();
    try {
      final data = await _service.getMessages(conversationId);
      activeConversationMeta =
          data['conversation'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(data['conversation'] as Map)
              : null;
      final raw = data['messages'];
      if (raw is List) {
        threadMessages = raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      error = null;
    } catch (e) {
      error = e;
      threadMessages = [];
    }
    isThreadLoading = false;
    notifyListeners();
    await refresh();
  }

  void appendThreadMessage(Map<String, dynamic> msg) {
    final id = '${msg['id'] ?? ''}'.trim();
    if (id.isNotEmpty) {
      final exists = threadMessages.any((m) => '${m['id']}' == id);
      if (exists) return;
    }
    threadMessages = [...threadMessages, msg];
    notifyListeners();
  }

  Future<Map<String, dynamic>> sendMessage(
    int conversationId,
    String content, {
    File? file,
  }) async {
    final row = await _service.sendMessage(conversationId, content, file: file);
    appendThreadMessage(row);
    await refresh();
    return row;
  }

  Future<Map<String, dynamic>> startConversation(
    int teacherId,
    String firstMessage,
  ) async {
    final data = await _service.startConversation(teacherId, firstMessage);
    await loadConversations();
    return data;
  }

  void clearThread() {
    threadMessages = [];
    activeConversationMeta = null;
    activeConversationId = null;
    notifyListeners();
  }
}
