// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter

import 'dart:html' as html;

void requestBrowserFullscreen() {
  html.document.documentElement?.requestFullscreen();
}

void exitBrowserFullscreen() {
  if (html.document.fullscreenElement != null) {
    html.document.exitFullscreen();
  }
}

bool get browserFullscreenActive => html.document.fullscreenElement != null;
