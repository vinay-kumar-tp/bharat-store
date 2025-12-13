import 'dart:math';
import 'package:uuid/uuid.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import '../models/otp_session.dart';
import '../models/user_session.dart';
import 'session_service.dart';

class AuthService {
  final SessionService _sessionService = SessionService();
  final Uuid _uuid = const Uuid();

  // ---------------------------------------------------------------------------
  // ⚠️ IMPORTANT: CONFIGURE YOUR SMTP SERVER HERE
  // For Gmail: Use App Password (https://myaccount.google.com/apppasswords)
  // ---------------------------------------------------------------------------
  static const String _smtpEmail = '1ms23ad065@msrit.edu';
  static const String _smtpPassword = 'csvmiowuqntzoajb';
  // ---------------------------------------------------------------------------

  // In-Memory OTP Storage (Since Firestore might not be configured yet)
  final Map<String, OtpSession> _localOtpCache = {};

  /// Send OTP via SMTP
  Future<void> sendOtp(String email) async {
    final otp = _generateOtp();
    final expiresAt = DateTime.now().add(const Duration(minutes: 5));

    print('Generated OTP for $email: $otp');

    // Store locally
    _localOtpCache[email] = OtpSession(
      email: email,
      otp: otp,
      expiresAt: expiresAt,
    );

    // Configure SMTP (Using Gmail preset for standard Gmail accounts)
    // Note: You must enable 2FA and generate an App Password for this to work.
    final smtpServer = gmail(_smtpEmail, _smtpPassword);

    // Create Message
    final message = Message()
      ..from = const Address(_smtpEmail, 'Bharat Store Team')
      ..recipients.add(email)
      ..subject = 'Your Login Verification Code'
      ..text =
          'Your verification code is: $otp\n\nThis code expires in 5 minutes.\n\n- Bharat Store';

    try {
      final sendReport = await send(message, smtpServer);
      print('Message sent: ${sendReport.toString()}');
    } catch (e) {
      print('SMTP Error: $e');
      // For development, we don't block the UI if email fails, so you can still read log
      // throw Exception('Failed to send email: $e');
      throw Exception('Failed to send email. Check logs for SMTP error.');
    }
  }

  /// Verify OTP
  Future<bool> verifyOtp(String email, String otp) async {
    // Check local cache
    if (!_localOtpCache.containsKey(email)) {
      throw Exception('No OTP request found. Please send code again.');
    }

    final session = _localOtpCache[email]!;

    if (session.isExpired) {
      _localOtpCache.remove(email);
      throw Exception('OTP expired.');
    }

    if (session.otp != otp) {
      return false;
    }

    // Success
    _localOtpCache.remove(email);
    return true;
  }

  /// Create Session
  Future<UserSession> createSession(String email) async {
    final token = _uuid.v4();
    final uid = _uuid.v4(); // Generate new local UID

    final session = UserSession(
      uid: uid,
      email: email,
      sessionToken: token,
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
    );

    // Store locally
    await _sessionService.writeSession(token, uid);

    return session;
  }

  /// Validate Session
  Future<bool> validateSession() async {
    final token = await _sessionService.readToken();
    return token != null;
  }

  /// Logout
  Future<void> logout() async {
    await _sessionService.clearSession();
  }

  /// Helper: Generate 6-digit OTP
  String _generateOtp() {
    final random = Random();
    int otp = 100000 + random.nextInt(900000);
    return otp.toString();
  }
}
