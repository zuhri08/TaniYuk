import 'package:flutter/material.dart';
import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'awal/logo_intro_screen.dart';
import 'services/firebase_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.initializeFirebase();
  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => const TaniYukApp(),
    ),
  );
}

// Alias for backwards compatibility with tests
typedef MyApp = TaniYukApp;

class TaniYukApp extends StatelessWidget {
  const TaniYukApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaniYuk',
      debugShowCheckedModeBanner: false,
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
      theme: AppTheme.light(),
      // Seluruh layar memakai palet terang, jadi tema gelap sistem tidak
      // dipakai agar kontras teks tetap terjaga.
      themeMode: ThemeMode.light,
      home: const LogoIntroScreen(),
    );
  }
}
