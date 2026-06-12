import 'package:flutter/foundation.dart';

/// Sidebar width + hamburger toggle for [AppShell] / [TopBar].
class AppShellController extends ChangeNotifier {
  bool _sidebarCollapsed = false;

  bool get sidebarCollapsed => _sidebarCollapsed;

  static const double expandedWidth = 220;
  static const double collapsedWidth = 60;

  double get sidebarWidth => _sidebarCollapsed ? collapsedWidth : expandedWidth;

  void toggleSidebar() {
    _sidebarCollapsed = !_sidebarCollapsed;
    notifyListeners();
  }

  void setSidebarCollapsed(bool value) {
    if (_sidebarCollapsed == value) return;
    _sidebarCollapsed = value;
    notifyListeners();
  }
}
