import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/session_viewmodel.dart';
import 'home_screen.dart';
import 'login/login_email_screen.dart';

class SplashSessionCheck extends StatefulWidget {
  const SplashSessionCheck({super.key});

  @override
  State<SplashSessionCheck> createState() => _SplashSessionCheckState();
}

class _SplashSessionCheckState extends State<SplashSessionCheck> {
  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Minimal delay for frame render
    await Future.delayed(const Duration(milliseconds: 500)); 

    if (!mounted) return;

    final sessionVM = context.read<SessionViewModel>();
    await sessionVM.checkActiveSession();

    if (!mounted) return;

    if (sessionVM.isLoggedIn) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginEmailScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.storefront_rounded, size: 80, color: Theme.of(context).primaryColor),
            const SizedBox(height: 24),
            Text(
              'Bharat Store',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 48),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
