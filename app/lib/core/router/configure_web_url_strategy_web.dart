// ignore_for_file: deprecated_member_use

import 'package:flutter_web_plugins/url_strategy.dart';

/// Use path URLs (`/prof/web`) instead of hash (`/#/prof/web`) so [Uri.base],
/// deep links, and GoRouter stay aligned on Flutter web.
void configureWebUrlStrategyIfWeb() {
  usePathUrlStrategy();
}
