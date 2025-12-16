import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class SessionViewModel extends ChangeNotifier {
  final AuthService _authService = AuthService();
  bool _isLoggedIn = false;
  bool _isLoading = true;

  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;

  /// Check if session is valid on startup
  Future<void> checkActiveSession() async {
    _isLoading = true;
    notifyListeners();

    _isLoggedIn = await _authService.validateSession();

    _isLoading = false;
    notifyListeners();
  }

  /// Logout action
  Future<void> logout() async {
    await _authService.logout();
    _isLoggedIn = false;
    notifyListeners();
  }
}
