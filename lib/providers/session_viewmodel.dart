import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class SessionViewModel extends ChangeNotifier {
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  bool _isLoggedIn = false;

  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;

  Future<void> checkActiveSession() async {
    _isLoading = true;
    notifyListeners();

    try {
      _isLoggedIn = await _authService.validateSession();
    } catch (e) {
      print('Session check failed: $e');
      _isLoggedIn = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _isLoggedIn = false;
    notifyListeners();
  }
}
