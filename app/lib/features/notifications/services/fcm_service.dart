import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/notifications/data/repositories/notification_repository.dart';

// Router navigator key must be set externally (from main app).
final GlobalKey<NavigatorState> profNavigatorKey =
    GlobalKey<NavigatorState>();

class FcmService {
  FcmService(this._repo);

  final NotificationRepository _repo;

  static const _channelId = 'profexcellent_main';
  static const _channelName = 'ProfExcellent';

  late final FlutterLocalNotificationsPlugin _localNotif;
  String? _currentToken;

  // ── Initialize ────────────────────────────────────────────────────────────────

  Future<void> initialize() async {
    _setupLocalNotifications();

    // 1. Request permission
    if (!kIsWeb) {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // 2. Get token
      _currentToken = await messaging.getToken();
      if (_currentToken != null) {
        await _saveToken(_currentToken!);
      }

      // Foreground / tap routing is handled in [main.dart] + [handleProfFcmOpenedApp].

      // Token refresh
      messaging.onTokenRefresh.listen((token) {
        _currentToken = token;
        _saveToken(token);
      });
    }
  }

  // ── Handle tap ────────────────────────────────────────────────────────────────

  void handleNotificationTap(RemoteMessage message) {
    final type = message.data['type'] ?? '';
    final chatId = message.data['chat_id'];

    final courseId = message.data['course_id'];
    final path = switch (type) {
      'started' when courseId != null && '$courseId'.isNotEmpty =>
        '/etudiant/live/$courseId',
      'reminder_10min' => '/etudiant/live',
      'attendance_absent' => '/teacher/attendance',
      'exam_result' => '/student/grades',
      'fee_due' || 'fee_overdue' => '/parent/fees',
      'new_message' when chatId != null =>
        '/chat/$chatId',
      'new_message' => '/chat',
      'announcement' => '/announcements',
      'report_card' => '/student/report-card',
      'admission_update' => '/school-admin/admissions',
      'leave_approved' ||
      'leave_rejected' =>
        '/teacher/leave',
      _ => '/notifications',
    };

    // Navigate using the router context
    final context = profNavigatorKey.currentContext;
    if (context != null) {
      GoRouter.of(context).push(path);
    }
  }

  // ── Show local notification ───────────────────────────────────────────────────

  void showLocalNotification(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    if (!Platform.isAndroid && !Platform.isIOS) return;

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@drawable/ic_notification',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    _localNotif.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(
          android: androidDetails, iOS: iosDetails),
    );
  }

  // ── Remove token (logout) ─────────────────────────────────────────────────────

  Future<void> removeToken() async {
    if (_currentToken != null) {
      await _repo.removeFcmToken(_currentToken!);
      _currentToken = null;
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  Future<void> _saveToken(String token) async {
    final platform = kIsWeb
        ? 'web'
        : Platform.isAndroid
            ? 'android'
            : 'ios';
    await _repo.updateFcmToken(token, platform);
  }

  void _setupLocalNotifications() {
    _localNotif = FlutterLocalNotificationsPlugin();

    const android =
        AndroidInitializationSettings('@mipmap/ic_notification');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    _localNotif.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
  }
}
