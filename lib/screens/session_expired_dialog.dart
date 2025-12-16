import 'package:flutter/material.dart';

class SessionExpiredDialog extends StatelessWidget {
  const SessionExpiredDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Session Expired'),
      content: const Text('Your session has expired. Please log in again.'),
      actions: [
        TextButton(
          onPressed: () {
             Navigator.of(context).pop();
          },
          child: const Text('OK'),
        ),
      ],
    );
  }
}
