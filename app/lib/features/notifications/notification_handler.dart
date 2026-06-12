import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/notifications/services/fcm_service.dart';
import 'package:profexcellent/features/student/controllers/student_attendance_controller.dart';
import 'package:profexcellent/features/student/controllers/student_grades_controller.dart';
import 'package:profexcellent/features/student/controllers/student_homework_controller.dart';
import 'package:profexcellent/features/student/controllers/student_lessons_controller.dart';
import 'package:profexcellent/features/student/controllers/student_live_controller.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/parent/controllers/parent_controller.dart';
import 'package:profexcellent/features/parent/controllers/parent_messages_controller.dart';
import 'package:profexcellent/features/student/controllers/student_messages_controller.dart';
import 'package:profexcellent/locator.dart';

/// Set from [main] before [runApp]; consumed when [ProfExcellentEntry] mounts.
RemoteMessage? pendingProfFcmInitialMessage;

/// Foreground FCM routing for ProfExcellent (extend per notification type).
void handleProfFcmForegroundMessage(RemoteMessage message) {
  final type = '${message.data['type'] ?? ''}';
  switch (type) {
    case 'live_started':
    case 'teacher_live':
      try {
        final sid =
            int.tryParse('${message.data['session_id'] ?? ''}'.trim()) ?? 0;
        final title = '${message.data['title'] ?? ''}'.trim().isNotEmpty
            ? message.data['title']!.toString().trim()
            : message.notification?.title?.trim();
        locator<StudentLiveController>().onLiveStartedNotification(
          sessionId: sid,
          title: title,
        );
      } catch (_) {}
      final ctx = profNavigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        final sid =
            int.tryParse('${message.data['session_id'] ?? ''}'.trim()) ?? 0;
        final ScaffoldMessengerState ms = ScaffoldMessenger.of(ctx);
        ms.hideCurrentMaterialBanner();
        ms.showMaterialBanner(
          MaterialBanner(
            content: Text(
              '${message.data['title'] ?? message.notification?.title ?? 'Class is live'}',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  ms.hideCurrentMaterialBanner();
                  if (sid > 0) {
                    GoRouter.of(ctx).go('/student/live/$sid');
                  }
                },
                child: const Text('JOIN NOW'),
              ),
              TextButton(
                onPressed: ms.hideCurrentMaterialBanner,
                child: const Text('Dismiss'),
              ),
            ],
          ),
        );
      }
      break;
    case 'live_scheduled':
      try {
        locator<StudentLiveController>().refresh();
      } catch (_) {}
      final ctx = profNavigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        final t =
            '${message.data['title'] ?? message.notification?.title ?? 'Class'}';
        ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(
          SnackBar(content: Text('New class scheduled: $t')),
        );
      }
      break;
    case 'new_lesson':
      try {
        locator<StudentLessonsController>().refresh();
      } catch (_) {}
      final ctx = profNavigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        final title =
            '${message.data['title'] ?? message.notification?.title ?? 'Lesson'}';
        ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(
          SnackBar(content: Text('New lesson: $title')),
        );
      }
      break;
    case 'new_homework':
      try {
        locator<StudentHomeworkController>().refresh();
      } catch (_) {}
      final hwCtx = profNavigatorKey.currentContext;
      if (hwCtx != null && hwCtx.mounted) {
        final title = '${message.data['title'] ?? 'Homework'}';
        ScaffoldMessenger.of(hwCtx).showSnackBar(
          SnackBar(content: Text('New homework: $title')),
        );
      }
      break;
    case 'new_grade':
      try {
        locator<StudentGradesController>().refresh();
      } catch (_) {}
      final gCtx = profNavigatorKey.currentContext;
      if (gCtx != null && gCtx.mounted) {
        final sub = '${message.data['subject'] ?? message.data['title'] ?? 'Grade'}';
        ScaffoldMessenger.of(gCtx).showSnackBar(
          SnackBar(content: Text('New grade posted for $sub')),
        );
      }
      break;
    case 'child_live_started':
      try {
        locator<ParentController>().refresh();
      } catch (_) {}
      final liveCtx = profNavigatorKey.currentContext;
      if (liveCtx != null && liveCtx.mounted) {
        ScaffoldMessenger.maybeOf(liveCtx)?.showSnackBar(
          const SnackBar(content: Text('Your child\'s class has started')),
        );
      }
      break;
    case 'child_new_grade':
      try {
        locator<ParentController>().refresh();
      } catch (_) {}
      final gCtx = profNavigatorKey.currentContext;
      if (gCtx != null && gCtx.mounted) {
        final childName = '${message.data['child_name'] ?? 'Your child'}'.trim();
        ScaffoldMessenger.maybeOf(gCtx)?.showSnackBar(
          SnackBar(content: Text('New grade for $childName')),
        );
      }
      break;
    case 'child_absent':
      try {
        locator<ParentController>().refresh();
      } catch (_) {}
      final aCtx = profNavigatorKey.currentContext;
      if (aCtx != null && aCtx.mounted) {
        final childName = '${message.data['child_name'] ?? 'Your child'}'.trim();
        showDialog<void>(
          context: aCtx,
          builder: (ctx) => AlertDialog(
            title: const Text('Absence recorded'),
            content: Text('Absence recorded for $childName'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      break;
    case 'child_late':
      try {
        locator<ParentController>().refresh();
      } catch (_) {}
      final lCtx = profNavigatorKey.currentContext;
      if (lCtx != null && lCtx.mounted) {
        final childName = '${message.data['child_name'] ?? 'Your child'}'.trim();
        ScaffoldMessenger.maybeOf(lCtx)?.showSnackBar(
          SnackBar(content: Text('$childName was marked late')),
        );
      }
      break;
    case 'new_message':
      try {
        locator<StudentMessagesController>().refresh();
      } catch (_) {}
      try {
        locator<ParentMessagesController>().refresh();
      } catch (_) {}
      final ctx = profNavigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        final name =
            '${message.data['teacher_name'] ?? message.data['sender_name'] ?? 'Teacher'}';
        final preview =
            '${message.data['preview'] ?? message.data['body'] ?? ''}'.trim();
        ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(
          SnackBar(content: Text('$name: $preview')),
        );
      }
      break;
    case 'new_attendance':
      try {
        locator<StudentAttendanceController>().refresh();
      } catch (_) {}
      final ctx = profNavigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        final sub = '${message.data['subject'] ?? 'Class'}';
        ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(
          SnackBar(content: Text('Attendance marked for $sub')),
        );
      }
      break;
    default:
      break;
  }
}

/// Cold start / tap routes when user opens the app from a notification.
void handleProfFcmOpenedApp(RemoteMessage message) {
  handleProfFcmOpenedData(message.data);
}

void handleProfFcmOpenedData(Map<String, dynamic> data) {
  final ctx = profNavigatorKey.currentContext;
  if (ctx == null || !ctx.mounted) return;
  final type = '${data['type'] ?? ''}';
  final go = GoRouter.of(ctx);
  switch (type) {
    case 'new_lesson':
      go.go('/student/lessons');
      break;
    case 'new_homework':
      go.go('/student/homework');
      break;
    case 'live_started':
    case 'teacher_live':
      final sid = int.tryParse('${data['session_id'] ?? ''}'.trim()) ?? 0;
      if (sid > 0) {
        go.go('/student/live/$sid');
      } else {
        go.go('/student/live');
      }
      break;
    case 'live_scheduled':
      go.go('/student/live');
      break;
    case 'new_grade':
      go.go('/student/grades');
      break;
    case 'new_message':
      final cid =
          int.tryParse('${data['conversation_id'] ?? ''}'.trim()) ?? 0;
      final role = locator<AuthProvider>().user?.role ?? '';
      if (role == 'parent') {
        if (cid > 0) {
          go.go('/parent/messages/$cid');
        } else {
          go.go('/parent/messages');
        }
      } else {
        if (cid > 0) {
          go.go('/student/messages/$cid');
        } else {
          go.go('/student/messages');
        }
      }
      break;
    case 'child_live_started':
    case 'child_new_grade':
    case 'child_absent':
    case 'child_late':
      go.go('/parent/home');
      break;
    case 'new_attendance':
      go.go('/student/attendance');
      break;
    default:
      break;
  }
}

/// Invoked after GoRouter mounts ([ProfExcellentEntry]) so navigation has context.
void consumePendingProfFcmInitialMessage() {
  final m = pendingProfFcmInitialMessage;
  pendingProfFcmInitialMessage = null;
  if (m != null) {
    handleProfFcmOpenedApp(m);
  }
}
