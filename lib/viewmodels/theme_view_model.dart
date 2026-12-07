import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeViewModel extends ChangeNotifier {
  final SharedPreferences _prefs;
  bool _isDark;

  ThemeViewModel(this._prefs) : _isDark = _prefs.getBool('dark_theme') ?? false;

  bool get isDarkTheme => _isDark;

  void toggleTheme(bool isDark) {
    _isDark = isDark;
    notifyListeners();
    _prefs.setBool('dark_theme', isDark);
  }
}
