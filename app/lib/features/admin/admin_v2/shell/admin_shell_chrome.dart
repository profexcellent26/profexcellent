import 'package:flutter/material.dart';

/// When present, [AdminShellScreen] provides top bar (title, refresh, locale, user).
/// Child screens should hide duplicate [AdminPageHeader] chrome.
class AdminShellChrome extends InheritedWidget {
  const AdminShellChrome({super.key, required super.child});

  static AdminShellChrome? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AdminShellChrome>();
  }

  @override
  bool updateShouldNotify(covariant InheritedWidget oldWidget) => false;
}
