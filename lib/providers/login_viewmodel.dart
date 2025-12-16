import 'dart:async';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class LoginViewModel extends ChangeNotifier {
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  String? _errorMessage;
  int _countdown = 0;
  Timer? _timer;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get countdown => _countdown;
  bool get canResend => _countdown == 0;

  /// Step 1: Request OTP
  Future<bool> onEmailSubmit(String email) async {
    _setLoading(true);
    _clearError();

    try {
      await _authService.sendOtp(email);
      startOtpTimer();
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  /// Step 2: Verify OTP
  Future<bool> onOtpSubmit(String email, String otp) async {
    _setLoading(true);
    _clearError();

    try {
      final isValid = await _authService.verifyOtp(email, otp);
      if (isValid) {
        await _authService.createSession(email);
        _setLoading(false);
        return true;
      } else {
        _setError('Invalid OTP');
        _setLoading(false);
        return false;
      }
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  void startOtpTimer() {
    _countdown = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 0) {
        _countdown--;
        notifyListeners();
      } else {
        timer.cancel();
      }
    });
    notifyListeners();
  }

  void handleResendOtp(String email) {
    if (canResend) {
      onEmailSubmit(email);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String msg) {
    _errorMessage = msg.replaceAll('Exception:', '').trim(); // Clean up message
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
