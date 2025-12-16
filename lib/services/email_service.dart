import 'package:cloud_functions/cloud_functions.dart';

class EmailService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  /// Calls the 'sendOtpEmail' Cloud Function
  Future<void> sendOtpEmail(String email, String otp) async {
    try {
      final callable = _functions.httpsCallable('sendOtpEmail');
      await callable.call(<String, dynamic>{
        'email': email,
        'otp': otp,
      });
    } on FirebaseFunctionsException catch (e) {
      throw Exception('Cloud Function Error: ${e.code} - ${e.message}');
    } catch (e) {
      throw Exception('Failed to send email: $e');
    }
  }
}
