import 'package:cloud_firestore/cloud_firestore.dart';

class OtpSession {
  final String email;
  final String otp;
  final DateTime expiresAt;
  final int attempts;

  OtpSession({
    required this.email,
    required this.otp,
    required this.expiresAt,
    this.attempts = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'otp': otp, // In production, hash this!
      'expiresAt': Timestamp.fromDate(expiresAt),
      'attempts': attempts,
    };
  }

  factory OtpSession.fromMap(Map<String, dynamic> map) {
    return OtpSession(
      email: map['email'] ?? '',
      otp: map['otp'] ?? '',
      expiresAt: (map['expiresAt'] as Timestamp).toDate(),
      attempts: map['attempts'] ?? 0,
    );
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}
