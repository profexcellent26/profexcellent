import 'package:flutter/material.dart';

import '../../config/app_config.dart';

class Constants {
  /// API host root (static assets, image URLs).
  static String get dommain => AppConfig.apiBaseUrl;

  /// ProfExcellent PHP REST API (`/api/...`).
  static String get profApiBase => AppConfig.profApiBase;

  /// Default HTTP base for API calls.
  static String get baseUrl => profApiBase;

  static const apiKey = '1234';
  static const scheme = 'academyapp';

  static final RouteObserver<ModalRoute<void>> singleCourseRouteObserver =
      RouteObserver<ModalRoute<void>>();
  static final RouteObserver<ModalRoute<void>> contentRouteObserver =
      RouteObserver<ModalRoute<void>>();
}
