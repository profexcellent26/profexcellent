// Web-only; isolated behind conditional import in [browser_route_uri.dart].
// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

/// Full browser URL including `#/…` hash routes. [Uri.base] on dart2js / wasm
/// has historically omitted or mishandled fragments in some embedded browsers,
/// which breaks GoRouter [initialLocation] for hash URLs.
Uri browserUriForRouting() {
  try {
    final href = html.window.location.href;
    if (href.isEmpty) return Uri.base;
    return Uri.parse(href);
  } catch (_) {
    return Uri.base;
  }
}
