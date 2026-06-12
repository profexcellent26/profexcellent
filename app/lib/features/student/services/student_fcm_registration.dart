import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

/// Registers the device FCM token with `/api/student/fcm-token` after login.
class StudentFcmRegistration {
  StudentFcmRegistration._();

  static Future<void> registerAfterLogin() async {
    if (kIsWeb) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      await AppData.saveFcmDeviceToken(token);
      await locator<ProfSchoolApiClient>().dio.post<Map<String, dynamic>>(
            '/api/student/fcm-token',
            data: <String, dynamic>{
              'token': token,
              'platform': _platform(),
            },
          );
    } catch (_) {}
  }

  static String _platform() {
    if (kIsWeb) return 'web';
    if (Platform.isIOS) return 'ios';
    return 'android';
  }
}
