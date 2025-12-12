import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const String _tokenKey = 'session_token';
  static const String _uidKey = 'user_uid';

  /// Save session details securely
  Future<void> writeSession(String token, String uid) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _uidKey, value: uid);
  }

  /// Read current session token
  Future<String?> readToken() async {
    return await _storage.read(key: _tokenKey);
  }

  /// Read current UID
  Future<String?> readUid() async {
    return await _storage.read(key: _uidKey);
  }

  /// Clear session data (Logout)
  Future<void> clearSession() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _uidKey);
  }
}
