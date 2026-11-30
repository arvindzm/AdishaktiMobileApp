import 'package:shared_preferences/shared_preferences.dart';

class SessionStorage {
  static const _roleKey = 'demo_user_role';
  static const _userIdKey = 'demo_user_id';
  static const _tokenKey = 'demo_user_token';
  static const _nameKey = 'demo_user_name';
  static const _emailKey = 'demo_user_email';
  static const _codeKey = 'demo_user_code';
  static const _photoKey = 'demo_user_photo';

  static String? _cachedRole;
  static String? _cachedUserId;
  static String? _cachedToken;

  static Future<void> saveSession(String role, String userId) async {
    _cachedRole = role;
    _cachedUserId = userId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_roleKey, role);
    await prefs.setString(_userIdKey, userId);
  }

  static Future<void> saveToken(String token) async {
    _cachedToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  static Future<String?> getToken() async {
    if (_cachedToken != null && _cachedToken!.isNotEmpty) return _cachedToken;
    final prefs = await SharedPreferences.getInstance();
    _cachedToken = prefs.getString(_tokenKey);
    return _cachedToken;
  }

  static Future<void> saveRole(String role) async {
    _cachedRole = role;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_roleKey, role);
  }

  static Future<String?> getUserId() async {
    if (_cachedUserId != null && _cachedUserId!.isNotEmpty) return _cachedUserId;
    final prefs = await SharedPreferences.getInstance();
    _cachedUserId = prefs.getString(_userIdKey);
    return _cachedUserId;
  }

  static Future<String?> getRole() async {
    if (_cachedRole != null && _cachedRole!.isNotEmpty) return _cachedRole;
    final prefs = await SharedPreferences.getInstance();
    _cachedRole = prefs.getString(_roleKey);
    return _cachedRole;
  }

  static Future<void> saveUserName(String v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, v);
  }

  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_nameKey);
  }

  static Future<void> saveUserEmail(String v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_emailKey, v);
  }

  static Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_emailKey);
  }

  static Future<void> saveUserCode(String v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_codeKey, v);
  }

  static Future<String?> getUserCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_codeKey);
  }

  /// Profile photo (data:image/...;base64,... or URL) of the logged-in user.
  /// Kept per user ID, so it is still there after logout / login on this device.
  static Future<void> saveUserPhoto(String v) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '${_photoKey}_${(await getUserId() ?? '').toUpperCase()}';
    if (v.isEmpty) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, v);
    }
  }

  static Future<String?> getUserPhoto() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('${_photoKey}_${(await getUserId() ?? '').toUpperCase()}');
  }

  static Future<void> clear() async {
    _cachedRole = null;
    _cachedUserId = null;
    _cachedToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_roleKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_tokenKey);
    await prefs.remove(_nameKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_codeKey);
  }
}