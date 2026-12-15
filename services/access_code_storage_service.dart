import 'package:shared_preferences/shared_preferences.dart';

abstract class AccessCodeStorage {
  Future<String> getRegisteredCode();
  Future<void> saveRegisteredCode(String newCode);
}

class SharedPreferencesAccessCodeStorage implements AccessCodeStorage {
  static const String defaultAccessCode = '000000';
  static const String _codeKey = 'registered_access_code_v2';

  @override
  Future<String> getRegisteredCode() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_codeKey);
    if (stored != null && stored.length == 6) {
      return stored;
    }
    await prefs.setString(_codeKey, defaultAccessCode);
    return defaultAccessCode;
  }

  @override
  Future<void> saveRegisteredCode(String newCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_codeKey, newCode);
  }
}
