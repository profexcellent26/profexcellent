import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kLocale = 'teacher_panel_locale';

/// Persists FR / EN / AR and drives [MaterialApp.locale].
class LocalePrefsController extends ChangeNotifier {
  Locale _locale = const Locale('fr');

  Locale get locale => _locale;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final code = p.getString(_kLocale);
    if (code != null && (code == 'en' || code == 'ar' || code == 'fr')) {
      _locale = Locale(code);
      notifyListeners();
    }
  }

  Future<void> setLocale(Locale locale) async {
    final code = locale.languageCode;
    if (code != 'en' && code != 'ar' && code != 'fr') return;
    _locale = Locale(code);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kLocale, code);
  }

  String labelFor(Locale l) {
    switch (l.languageCode) {
      case 'en':
        return 'EN';
      case 'ar':
        return 'AR';
      default:
        return 'FR';
    }
  }
}
