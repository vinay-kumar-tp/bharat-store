import 'package:cloud_firestore/cloud_firestore.dart';

class UserSession {
  final String uid;
  final String email;
  final String sessionToken;
  final DateTime createdAt;
  final DateTime expiresAt;

  UserSession({
    required this.uid,
    required this.email,
    required this.sessionToken,
    required this.createdAt,
    required this.expiresAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'sessionToken': sessionToken,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
    };
  }

  factory UserSession.fromMap(Map<String, dynamic> map) {
    return UserSession(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      sessionToken: map['sessionToken'] ?? '',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      expiresAt: (map['expiresAt'] as Timestamp).toDate(),
    );
  }

  bool get isValid => DateTime.now().isBefore(expiresAt);
}
