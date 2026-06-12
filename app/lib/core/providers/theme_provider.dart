import 'package:flutter/material.dart';
import 'package:profexcellent/common/data/app_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// LMS / storefront light–dark toggle ([AppData] persistence).
class ThemeProvider extends ChangeNotifier {
  ThemeProvider() {
    AppData.getIsLightMode().then((value) {
      isLightMode = value;
      notifyListeners();
    });
  }

  bool isLightMode = true;

  Future<void> setTheme(bool isDark) async {
    isLightMode = !isDark;
    await AppData.saveIsLightMode(isLightMode);
    notifyListeners();
  }
}

class AdminThemeProvider extends ChangeNotifier {
  static const _prefsKey = 'admin_theme';

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;
  bool get isSystem => _mode == ThemeMode.system;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_prefsKey);
    if (value == 'dark') {
      _mode = ThemeMode.dark;
    } else if (value == 'light') {
      _mode = ThemeMode.light;
    } else {
      _mode = ThemeMode.system;
    }
    notifyListeners();
  }

  Future<void> toggle() async {
    _mode = isDark ? ThemeMode.light : ThemeMode.dark;
    await _persist();
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final value = switch (_mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_prefsKey, value);
  }
}
