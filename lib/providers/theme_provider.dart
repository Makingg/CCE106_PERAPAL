import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ThemeProvider persists the user's light/dark preference.
class ThemeProvider extends ChangeNotifier {
  bool _isDark = false;
  bool get isDark => _isDark;

  Future<void> initialize() async {
    final preferences = await SharedPreferences.getInstance();
    _isDark = preferences.getBool('perapal_dark_theme') ?? false;
    notifyListeners();
  }

  Future<void> setDark(bool value) async {
    _isDark = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('perapal_dark_theme', value);
    notifyListeners();
  }
}
