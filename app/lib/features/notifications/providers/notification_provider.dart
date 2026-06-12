import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/notifications/data/models/announcement_model.dart';
import 'package:profexcellent/features/notifications/data/models/notification_model.dart';
import 'package:profexcellent/features/notifications/data/repositories/notification_repository.dart';

enum NotificationUiState { idle, loading, loaded, error, empty }

class NotificationProvider extends ChangeNotifier {
  NotificationProvider(this._repo);

  final NotificationRepository _repo;

  NotificationUiState _state = NotificationUiState.idle;
  NotificationUiState get state => _state;

  String? _errorKey;
  String? get errorKey => _errorKey;

  // ── Notifications ─────────────────────────────────────────────────────────────

  List<NotificationModel> _notifications = [];
  List<NotificationModel> get notifications =>
      List.unmodifiable(_notifications);

  int _unreadCount = 0;
  int get unreadCount => _unreadCount;

  int _page = 1;
  int? _lastPage;
  bool _loadingMore = false;
  bool get loadingMore => _loadingMore;
  bool get hasMore =>
      _lastPage != null ? _page < _lastPage! : _notifications.length >= 20;

  Future<void> loadNotifications({bool append = false}) async {
    _errorKey = null;
    if (!append) {
      _state = NotificationUiState.loading;
      _page = 1;
      notifyListeners();
    } else {
      _loadingMore = true;
      notifyListeners();
    }
    try {
      final next = append ? _page + 1 : 1;
      final r =
          await _repo.loadNotifications(page: next);
      _lastPage = r.lastPage;
      _page = next;
      _unreadCount = r.unreadCount;
      _notifications = append
          ? [..._notifications, ...r.items]
          : r.items;
      _state = _notifications.isEmpty
          ? NotificationUiState.empty
          : NotificationUiState.loaded;
    } on NotificationRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = NotificationUiState.error;
      if (!append) _notifications = [];
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = NotificationUiState.error;
      if (!append) _notifications = [];
    }
    _loadingMore = false;
    notifyListeners();
  }

  Future<void> markRead(String id) async {
    _errorKey = null;
    try {
      await _repo.markRead(id);
      _notifications = _notifications
          .map((n) => n.id == id
              ? NotificationModel.fromJson({
                  'id': n.id,
                  'title': n.title,
                  'body': n.body,
                  'type': n.type,
                  'channel': n.channel,
                  'status': 'read',
                  'data_json': n.dataJson,
                  'sent_at': n.sentAt?.toIso8601String(),
                  'read_at': DateTime.now().toIso8601String(),
                  'created_at': n.createdAt?.toIso8601String(),
                })
              : n)
          .toList();
      _unreadCount = (_unreadCount - 1).clamp(0, 9999);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markAllRead(String recipientId) async {
    _errorKey = null;
    try {
      await _repo.markAllRead(recipientId);
      _notifications = _notifications
          .map((n) => NotificationModel.fromJson({
                'id': n.id,
                'title': n.title,
                'body': n.body,
                'type': n.type,
                'channel': n.channel,
                'status': 'read',
                'data_json': n.dataJson,
                'sent_at': n.sentAt?.toIso8601String(),
                'read_at': DateTime.now().toIso8601String(),
                'created_at': n.createdAt?.toIso8601String(),
              }))
          .toList();
      _unreadCount = 0;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshUnreadCount(String recipientId) async {
    try {
      _unreadCount = await _repo.getUnreadCount(recipientId);
      notifyListeners();
    } catch (_) {}
  }

  // ── Announcements ─────────────────────────────────────────────────────────────

  List<AnnouncementModel> _announcements = [];
  List<AnnouncementModel> get announcements =>
      List.unmodifiable(_announcements);

  Future<void> loadAnnouncements({
    String status = 'published',
  }) async {
    _errorKey = null;
    _state = NotificationUiState.loading;
    notifyListeners();
    try {
      _announcements = await _repo.loadAnnouncements(status: status);
      _state = _announcements.isEmpty
          ? NotificationUiState.empty
          : NotificationUiState.loaded;
    } catch (_) {
      _state = NotificationUiState.error;
      _errorKey = 'app.error.generic';
    }
    notifyListeners();
  }

  Future<void> createAnnouncement(Map<String, dynamic> data) async {
    _state = NotificationUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final ann = await _repo.createAnnouncement(data);
      _announcements = [ann, ..._announcements];
      _state = NotificationUiState.loaded;
    } on NotificationRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = NotificationUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = NotificationUiState.error;
    }
    notifyListeners();
  }

  Future<void> publishAnnouncement(String id) async {
    _errorKey = null;
    try {
      await _repo.publishAnnouncement(id);
      _announcements = _announcements
          .map((a) => a.id == id
              ? AnnouncementModel.fromJson({
                  ...a.toJson(),
                  'id': a.id,
                  'status': 'published',
                  'published_at': DateTime.now().toIso8601String(),
                  'author_name': a.authorName,
                })
              : a)
          .toList();
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  Future<void> archiveAnnouncement(String id) async {
    _errorKey = null;
    try {
      await _repo.archiveAnnouncement(id);
      _announcements =
          _announcements.where((a) => a.id != id).toList();
      notifyListeners();
    } catch (_) {}
  }

  // ── Preferences ───────────────────────────────────────────────────────────────

  List<Map<String, dynamic>> _preferences = [];
  List<Map<String, dynamic>> get preferences =>
      List.unmodifiable(_preferences);

  Future<void> loadPreferences(String userId) async {
    try {
      _preferences = await _repo.loadPreferences(userId);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> savePreferences(Map<String, dynamic> data) async {
    _errorKey = null;
    try {
      await _repo.savePreferences(data);
      await loadPreferences('');
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  void addUnread(int count) {
    _unreadCount += count;
    notifyListeners();
  }
}
