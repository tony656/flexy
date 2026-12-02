import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static bool get isDarkMode => _prefs?.getBool('isDarkMode') ?? false;
  static Future<void> setDarkMode(bool value) async => await _prefs?.setBool('isDarkMode', value);

  static bool get isBiometricEnabled => _prefs?.getBool('isBiometricEnabled') ?? false;
  static Future<void> setBiometricEnabled(bool value) async => await _prefs?.setBool('isBiometricEnabled', value);

  static Future<void> clear() async => await _prefs?.clear();
}
