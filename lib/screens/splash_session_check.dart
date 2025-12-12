import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/session_viewmodel.dart';
import 'home_screen.dart';
import 'login/login_email_screen.dart';

class SplashSessionCheck extends StatefulWidget {
  const SplashSessionCheck({Key? key}) : super(key: key);

  @override
  State<SplashSessionCheck> createState() => _SplashSessionCheckState();
}

class _SplashSessionCheckState extends State<SplashSessionCheck> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  void _checkSession() async {
    // Wait a bit for smooth UX (optional)
    await Future.delayed(const Duration(seconds: 1));
    
    if (mounted) {
      await context.read<SessionViewModel>().checkActiveSession();
      
      final isLoggedIn = context.read<SessionViewModel>().isLoggedIn;
      
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => isLoggedIn 
                ? const HomeScreen() 
                : const LoginEmailScreen(),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Your Logo Here
            Icon(Icons.storefront, size: 80, color: Theme.of(context).primaryColor),
            const SizedBox(height: 16),
             Text(
              'Bharat Store',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold
              ),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

