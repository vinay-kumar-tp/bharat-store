import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/database_service.dart';
import 'providers/theme_provider.dart';
import 'theme/app_theme.dart';
import 'providers/language_provider.dart';
import 'providers/login_viewmodel.dart';
import 'providers/session_viewmodel.dart';
import 'screens/splash_session_check.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase (Expects google-services.json in android/app)
  try {
     await Firebase.initializeApp(); 
  } catch (e) {
     print("Firebase Init Error: $e");
  }

  await Hive.initFlutter();
  await Hive.openBox('settings');
  
  final dbService = DatabaseService();
  await dbService.init(); // Ensure DB service is ready if needed
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => SessionViewModel()),
        ChangeNotifierProvider(create: (_) => LoginViewModel()),
      ],
      child: Consumer2<ThemeProvider, LanguageProvider>(
        builder: (context, themeProvider, languageProvider, child) {
          return MaterialApp(
            title: 'Bharat Store',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            locale: languageProvider.currentLocale,
            home: const SplashSessionCheck(),
          );
        },
      ),
    );
  }
}
