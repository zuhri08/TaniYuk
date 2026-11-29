import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../widgets/taniyuk_logo.dart';
import 'splash_screen.dart';

/// Layar pertama setiap aplikasi dibuka: animasi logo TaniYuk (±3 detik),
/// lalu berpindah (memudar) ke halaman sambutan.
///
/// Urutan animasi: kotak-kotak kecil melayang ke tengah -> membentuk huruf TY
/// -> tangan menjulur memegang huruf T -> daun muncul di atas huruf Y.
class LogoIntroScreen extends StatefulWidget {
  const LogoIntroScreen({super.key});

  @override
  State<LogoIntroScreen> createState() => _LogoIntroScreenState();
}

class _LogoIntroScreenState extends State<LogoIntroScreen> {
  Timer? _holdTimer;
  Timer? _safetyTimer;
  bool _scheduled = false;
  bool _reduce = false;
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scheduled) return;
    _scheduled = true;
    _reduce = MediaQuery.disableAnimationsOf(context);
    // Pengaman: apa pun yang terjadi, jangan menahan pengguna lebih dari 6 detik.
    _safetyTimer = Timer(const Duration(seconds: 6), _next);
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _safetyTimer?.cancel();
    super.dispose();
  }

  // Animasi 2,5 detik + jeda 0,5 detik agar logo utuh sempat terlihat = ±3 detik.
  void _onFinished() {
    _holdTimer?.cancel();
    _holdTimer = Timer(Duration(milliseconds: _reduce ? 900 : 500), _next);
  }

  void _next() {
    if (_done || !mounted) return;
    _done = true;
    _holdTimer?.cancel();
    _safetyTimer?.cancel();
    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (context, animation, secondaryAnimation) => const SplashScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final logoW = math.min(screenW * 0.78, 340.0);

    // Latar terang agar warna logo asli tampil persis seperti desainnya.
    return Scaffold(
      backgroundColor: Colors.white,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.1),
              radius: 0.95,
              colors: [Colors.white, Color(0xFFEAF7EF)],
            ),
          ),
          child: Center(
            child: AnimatedTaniYukLogo(
              width: logoW,
              duration: const Duration(milliseconds: 2500),
              tagline: 'Mitra Digital Pertanian Indonesia',
              taglineColor: AppColors.moss,
              onFinished: _onFinished,
            ),
          ),
        ),
      ),
    );
  }
}
