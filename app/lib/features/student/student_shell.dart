import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/features/student/controllers/student_dashboard_controller.dart';
import 'package:profexcellent/features/student/controllers/student_homework_controller.dart';
import 'package:profexcellent/features/student/controllers/student_lessons_controller.dart';
import 'package:profexcellent/features/student/controllers/student_live_controller.dart';
import 'package:profexcellent/features/student/controllers/student_messages_controller.dart';
import 'package:profexcellent/features/student/widgets/student_bottom_nav.dart';
import 'package:profexcellent/locator.dart';

/// Wraps centre élève routes with shared bottom navigation and parallel data load.
class StudentShell extends StatefulWidget {
  const StudentShell({super.key, required this.child});

  final Widget child;

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  StreamSubscription<String>? _tokenSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
    if (!kIsWeb) {
      _tokenSub =
          FirebaseMessaging.instance.onTokenRefresh.listen(_onTokenRefresh);
    }
  }

  Future<void> _bootstrap() async {
    await Future.wait([
      locator<StudentDashboardController>().loadSummary(),
      locator<StudentLessonsController>().loadLessons(),
      locator<StudentLiveController>().loadSessions(),
      locator<StudentHomeworkController>().loadHomework(),
      locator<StudentMessagesController>().loadConversations(),
    ]);
  }

  Future<void> _onTokenRefresh(String token) async {
    await AppData.saveFcmDeviceToken(token);
    try {
      await locator<ProfSchoolApiClient>().dio.post<Map<String, dynamic>>(
            '/api/student/fcm-token',
            data: <String, dynamic>{
              'token': token,
              'platform': _platformLabel(),
            },
          );
    } catch (_) {}
  }

  String _platformLabel() {
    if (kIsWeb) return 'web';
    if (Platform.isIOS) return 'ios';
    return 'android';
  }

  @override
  void dispose() {
    _tokenSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final msg = locator<StudentMessagesController>();
    final live = locator<StudentLiveController>();
    final hw = locator<StudentHomeworkController>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: widget.child,
      bottomNavigationBar: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[msg, live, hw]),
        builder: (context, _) => const StudentBottomNav(),
      ),
    );
  }
}
