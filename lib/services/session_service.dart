import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const String _tokenKey = 'session_token';
  
  /// Write session token securely
  Future<void> writeSession(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  /// Read session token
  Future<String?> readSession() async {
    return await _storage.read(key: _tokenKey);
  }

  /// Clear session
  Future<void> clearSession() async {
    await _storage.delete(key: _tokenKey);
  }
}
