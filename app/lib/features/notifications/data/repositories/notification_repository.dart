import 'dart:convert';

import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/notifications/data/models/announcement_model.dart';
import 'package:profexcellent/features/notifications/data/models/notification_model.dart';

class NotificationRepositoryException implements Exception {
  NotificationRepositoryException(this.messageKey);
  final String messageKey;
}

class NotificationRepository {
  String get _base => '${Constants.baseUrl}';

  // ── Notifications ─────────────────────────────────────────────────────────────

  Future<({List<NotificationModel> items, int unreadCount, int? lastPage})>
      loadNotifications({String? status, int page = 1}) async {
    final qp = <String, String>{
      'page': '$page',
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final uri = Uri.parse('${_base}notifications')
        .replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final rawItems = data is Map ? (data['notifications'] ?? []) : [];
    final meta = data is Map ? data['meta'] : null;
    final items = (rawItems as List)
        .whereType<Map>()
        .map((e) =>
            NotificationModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return (
      items: items,
      unreadCount:
          meta is Map ? int.tryParse('${meta['unread'] ?? 0}') ?? 0 : 0,
      lastPage:
          meta is Map ? int.tryParse('${meta['last_page'] ?? ''}') : null,
    );
  }

  Future<void> markRead(String id) async {
    final res = await httpPutWithToken(
        '${_base}notifications/$id/read', {});
    _decode(res.body, res.statusCode);
  }

  Future<void> markAllRead(String recipientId) async {
    final uri =
        Uri.parse('${_base}notifications/read-all').replace(
      queryParameters: {'recipient_id': recipientId},
    );
    final res = await httpPutWithToken(uri.toString(), {});
    _decode(res.body, res.statusCode);
  }

  Future<int> getUnreadCount(String recipientId) async {
    final uri =
        Uri.parse('${_base}notifications/unread-count').replace(
      queryParameters: {'recipient_id': recipientId},
    );
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    return data is Map
        ? int.tryParse('${data['count'] ?? 0}') ?? 0
        : 0;
  }

  // ── Announcements ─────────────────────────────────────────────────────────────

  Future<List<AnnouncementModel>> loadAnnouncements({
    String status = 'published',
  }) async {
    final uri =
        Uri.parse('${_base}announcements').replace(
      queryParameters: {'status': status},
    );
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final raw = data is Map
        ? (data['announcements'] ?? data['items'] ?? [])
        : [];
    return (raw as List)
        .whereType<Map>()
        .map((e) =>
            AnnouncementModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<AnnouncementModel> createAnnouncement(
      Map<String, dynamic> body) async {
    final res = await httpPostWithToken('${_base}announcements', body);
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    final aMap =
        data is Map ? (data['announcement'] ?? data) : {};
    return AnnouncementModel.fromJson(
        Map<String, dynamic>.from(aMap as Map));
  }

  Future<void> publishAnnouncement(String id) async {
    final res = await httpPostWithToken(
        '${_base}announcements/$id/publish', {});
    _decode(res.body, res.statusCode);
  }

  Future<void> archiveAnnouncement(String id) async {
    final res = await httpPostWithToken(
        '${_base}announcements/$id/archive', {});
    _decode(res.body, res.statusCode);
  }

  // ── FCM tokens ────────────────────────────────────────────────────────────────

  Future<void> updateFcmToken(String token, String platform) async {
    try {
      await httpPostWithToken('${_base}fcm/token', {
        'token': token,
        'platform': platform,
      });
    } catch (_) {}
  }

  Future<void> removeFcmToken(String token) async {
    try {
      await httpDeleteWithToken('${_base}fcm/token', {'token': token});
    } catch (_) {}
  }

  // ── Preferences ───────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> loadPreferences(
      String userId) async {
    final uri =
        Uri.parse('${_base}notification-preferences').replace(
      queryParameters: {'user_id': userId},
    );
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final raw =
        data is Map ? (data['preferences'] ?? []) : [];
    return (raw as List)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> savePreferences(Map<String, dynamic> body) async {
    final res = await httpPutWithToken(
        '${_base}notification-preferences', body);
    _decode(res.body, res.statusCode);
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  Map<String, dynamic> _decode(
    String body,
    int statusCode, {
    bool created = false,
  }) {
    final map = jsonDecode(body);
    if (map is! Map<String, dynamic>) {
      throw NotificationRepositoryException('app.error.server');
    }
    final ok = created
        ? (statusCode == 200 || statusCode == 201)
        : statusCode == 200;
    if (!ok || map['success'] != true) {
      throw NotificationRepositoryException('app.error.generic');
    }
    return map;
  }
}
