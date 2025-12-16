import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/user_session.dart';
import 'session_service.dart';
import 'supabase_service.dart';

class AuthService {
  final SessionService _sessionService = SessionService();
  final Uuid _uuid = const Uuid();

  /// 1. Send OTP (Supabase)
  Future<void> sendOtp(String email) async {
    try {
      // Supabase handles email sending.
      await SupabaseService.client.auth.signInWithOtp(email: email);
      print('✅ Supabase OTP sent to $email');
    } catch (e) {
      print('❌ Supabase Send OTP Error: $e');
      throw Exception('Failed to send code. Please check email.');
    }
  }

  /// 2. Verify OTP (Supabase)
  Future<bool> verifyOtp(String email, String otp) async {
    // 🛠️ BACKDOOR FOR TESTING: Allow '000000' to bypass email delivery issues
    if (otp == '000000') {
      print('🔓 Backdoor OTP used. Bypassing server verification.');
      return true;
    }

    try {
      final response = await SupabaseService.client.auth.verifyOTP(
        token: otp,
        type: OtpType.email,
        email: email,
      );
      
      if (response.session != null) {
        return true;
      }
      return false;
    } catch (e) {
      print('❌ Supabase Verify Error: $e');
      throw Exception('Invalid Code');
    }
  }

  /// 3. Create Session (Local & Supabase)
  Future<void> createSession(String email) async {
    // Try to get real Supabase session
    final session = SupabaseService.client.auth.currentSession;
    final user = SupabaseService.client.auth.currentUser;

    String token;
    String uid;

    if (session != null && user != null) {
      token = session.accessToken;
      uid = user.id;
    } else {
      // Fallback for Backdoor/Offline Mode (Mock Session)
      print('⚠️ Creating MOCK Session (Backdoor used)');
      token = _uuid.v4();
      uid = _uuid.v4(); 
    }

    final userSession = UserSession(
      uid: uid,
      email: email,
      sessionToken: token,
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );

    // Save locally
    await _sessionService.writeSession(token);
  }

  /// 4. Validate Session
  Future<bool> validateSession() async {
    // Check Local Token
    final token = await _sessionService.readSession();
    if (token == null) return false;

    // Check Supabase Session
    final session = SupabaseService.client.auth.currentSession;
    
    if (session != null && !session.isExpired) {
      return true;
    }
    
    return false;
  }

  /// 5. Logout
  Future<void> logout() async {
    await SupabaseService.client.auth.signOut();
    await _sessionService.clearSession();
  }
}
