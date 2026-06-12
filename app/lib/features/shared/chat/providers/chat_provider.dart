import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/chat/data/models/chat_model.dart';
import 'package:profexcellent/features/shared/chat/data/models/chat_participant_model.dart';
import 'package:profexcellent/features/shared/chat/data/models/message_model.dart';
import 'package:profexcellent/features/shared/chat/data/repositories/chat_repository.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider(this._repo);

  final ChatRepository _repo;

  // ── State ─────────────────────────────────────────────────────────────────────

  List<ChatModel> _chats = [];
  List<ChatModel> get chats => List.unmodifiable(_chats);

  List<MessageModel> _activeMessages = [];
  List<MessageModel> get activeMessages =>
      List.unmodifiable(_activeMessages);

  String? _activeChatId;
  String? get activeChatId => _activeChatId;

  int _totalUnread = 0;
  int get totalUnread => _totalUnread;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSending = false;
  bool get isSending => _isSending;

  List<ChatParticipantModel> _participants = [];
  List<ChatParticipantModel> get participants =>
      List.unmodifiable(_participants);

  List<Map<String, dynamic>> _searchResults = [];
  List<Map<String, dynamic>> get searchResults =>
      List.unmodifiable(_searchResults);

  String? _errorKey;
  String? get errorKey => _errorKey;

  // Current session
  String? _userId;
  String? _userName;
  String? _userAvatar;

  // Stream subscriptions
  StreamSubscription<List<ChatModel>>? _chatsSub;
  StreamSubscription<List<MessageModel>>? _messagesSub;
  StreamSubscription<int>? _unreadSub;

  // ── Init ──────────────────────────────────────────────────────────────────────

  Future<void> initChats(
    String userId,
    String schoolId, {
    String? userName,
    String? userAvatar,
  }) async {
    _userId = userId;
    _userName = userName;
    _userAvatar = userAvatar;

    await _repo.setOnlineStatus(userId, true);

    _chatsSub?.cancel();
    _chatsSub = _repo.getUserChats(userId, schoolId).listen(
      (chats) {
        _chats = chats;
        notifyListeners();
      },
      onError: (_) {},
    );

    _unreadSub?.cancel();
    _unreadSub =
        _repo.getTotalUnreadCount(userId, schoolId).listen(
      (count) {
        _totalUnread = count;
        notifyListeners();
      },
      onError: (_) {},
    );
  }

  // ── Open chat ─────────────────────────────────────────────────────────────────

  void openChat(String chatId) {
    _activeChatId = chatId;
    _activeMessages = [];
    _messagesSub?.cancel();
    _messagesSub = _repo.getMessages(chatId).listen(
      (msgs) {
        _activeMessages = msgs;
        notifyListeners();
      },
      onError: (_) {},
    );
    if (_userId != null) {
      _repo.markMessagesRead(chatId, _userId!);
    }
    notifyListeners();
  }

  Future<void> openOrCreateDirectChat(
    String otherUserId,
    String schoolId,
  ) async {
    if (_userId == null) return;
    _isLoading = true;
    notifyListeners();
    try {
      final chatId = await _repo.getOrCreateDirectChat(
        _userId!,
        otherUserId,
        schoolId,
      );
      openChat(chatId);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Send ──────────────────────────────────────────────────────────────────────

  Future<void> sendText(String content) async {
    if (_activeChatId == null ||
        _userId == null ||
        content.trim().isEmpty) return;
    _isSending = true;
    _errorKey = null;
    notifyListeners();
    try {
      await _repo.sendMessage(
        chatId: _activeChatId!,
        senderId: _userId!,
        senderName: _userName ?? '',
        senderAvatar: _userAvatar,
        content: content.trim(),
      );
    } catch (_) {
      _errorKey = 'app.error.generic';
    }
    _isSending = false;
    notifyListeners();
  }

  Future<void> sendImage(String fileUrl, String fileName) async {
    if (_activeChatId == null || _userId == null) return;
    _isSending = true;
    _errorKey = null;
    notifyListeners();
    try {
      await _repo.sendMessage(
        chatId: _activeChatId!,
        senderId: _userId!,
        senderName: _userName ?? '',
        senderAvatar: _userAvatar,
        content: fileName,
        type: 'image',
        fileUrl: fileUrl,
        fileName: fileName,
      );
    } catch (_) {
      _errorKey = 'app.error.generic';
    }
    _isSending = false;
    notifyListeners();
  }

  Future<void> sendFile(String fileUrl, String fileName) async {
    if (_activeChatId == null || _userId == null) return;
    _isSending = true;
    _errorKey = null;
    notifyListeners();
    try {
      await _repo.sendMessage(
        chatId: _activeChatId!,
        senderId: _userId!,
        senderName: _userName ?? '',
        senderAvatar: _userAvatar,
        content: fileName,
        type: 'file',
        fileUrl: fileUrl,
        fileName: fileName,
      );
    } catch (_) {
      _errorKey = 'app.error.generic';
    }
    _isSending = false;
    notifyListeners();
  }

  Future<void> markRead(String chatId) async {
    if (_userId == null) return;
    await _repo.markMessagesRead(chatId, _userId!);
  }

  Future<void> deleteMessage(String chatId, String messageId) async {
    await _repo.deleteMessage(chatId, messageId);
  }

  // ── Search users ──────────────────────────────────────────────────────────────

  bool _searchingUsers = false;
  bool get searchingUsers => _searchingUsers;

  Future<void> searchUsers(String query, String schoolId) async {
    if (query.length < 2) {
      _searchResults = [];
      notifyListeners();
      return;
    }
    _searchingUsers = true;
    notifyListeners();
    try {
      final uri = Uri.parse('${Constants.baseUrl}users/search')
          .replace(queryParameters: {
        'q': query,
        'school_id': schoolId,
      });
      final res = await httpGetWithToken(uri.toString());
      if (res.statusCode == 200) {
        // ignore: avoid_dynamic_calls
        final body = res.body;
        final decoded = _safeJson(body);
        final data = decoded['data'];
        final usersRaw = data is Map
            ? (data['users'] ?? data['items'] ?? [])
            : [];
        if (usersRaw is List) {
          _searchResults = usersRaw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (_) {
      _searchResults = [];
    }
    _searchingUsers = false;
    notifyListeners();
  }

  Future<void> createGroupChat(
      String classId, String schoolId) async {
    // Participants fetched from students/teachers in class
    await _repo.getOrCreateGroupChat(classId, schoolId, [
      _userId ?? '',
    ]);
    notifyListeners();
  }

  // ── Cleanup ───────────────────────────────────────────────────────────────────

  void disposeStreams() {
    _chatsSub?.cancel();
    _messagesSub?.cancel();
    _unreadSub?.cancel();
    if (_userId != null) {
      _repo.setOnlineStatus(_userId!, false);
    }
    _chats = [];
    _activeMessages = [];
    _totalUnread = 0;
    _userId = null;
  }

  @override
  void dispose() {
    disposeStreams();
    super.dispose();
  }

  Map<String, dynamic> _safeJson(String s) {
    try {
      return jsonDecode(s) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }
}
