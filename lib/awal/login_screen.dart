import 'package:flutter/material.dart';
import 'register_screen.dart';
import '../main_navigation.dart';
import '../services/firebase_service.dart';
import '../services/app_store.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onLogin() async {
    final identity = _emailController.text.trim();
    final password = _passwordController.text;

    if (identity.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan email dan kata sandi terlebih dahulu.')),
      );
      return;
    }

    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi minimal 6 karakter.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final userCred = await FirebaseService.loginUser(
        email: identity,
        password: password,
      );

      if (!mounted) return;

      final uid = userCred?.user?.uid;
      final profileDoc = uid != null ? await FirebaseService.getUserProfileFromFirestore(uid) : null;

      final realName = profileDoc?['name'] as String? ?? userCred?.user?.displayName ?? identity.split('@').first;
      final realPhone = profileDoc?['phone'] as String? ?? '081234567890';
      final realLocation = profileDoc?['location'] as String? ?? 'Surabaya, Jawa Timur';

      AppStore.instance.updateProfile(
        name: realName,
        email: userCred?.user?.email ?? identity,
        phone: realPhone,
        location: realLocation,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✨ Berhasil masuk sebagai ${userCred?.user?.email ?? identity}'),
          backgroundColor: const Color(0xFF132E25),
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainNavigation()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });

      String errorMessage = 'Email atau kata sandi yang Anda masukkan salah.';
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('user-not-found') || errStr.contains('invalid-credential')) {
        errorMessage = 'Akun belum terdaftar atau email/kata sandi salah.';
      } else if (errStr.contains('wrong-password')) {
        errorMessage = 'Kata sandi yang Anda masukkan salah. Silakan coba lagi.';
      } else if (errStr.contains('invalid-email')) {
        errorMessage = 'Format email tidak valid.';
      } else if (errStr.contains('network-request-failed')) {
        errorMessage = 'Gagal terhubung ke jaringan. Periksa koneksi internet Anda.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: const Color(0xFF991B1B),
        ),
      );
    }
  }

  void _onDemoLogin() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const MainNavigation()),
      (route) => false,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✨ Berhasil masuk dengan Akun Demo (Budi Santoso - Petani Surabaya)')),
    );
  }

  void _onGoogleLogin() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final userCred = await FirebaseService.loginWithGoogle();
      if (!mounted) return;

      final email = userCred?.user?.email ?? 'petani.google@taniyuk.id';
      final name = userCred?.user?.displayName ?? 'Petani Google TaniYuk';

      AppStore.instance.updateProfile(
        name: name,
        email: email,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✨ Berhasil masuk dengan Akun Google ($email)'),
          backgroundColor: const Color(0xFF132E25),
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainNavigation()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal masuk dengan Google. Silakan coba lagi.'),
          backgroundColor: Color(0xFF991B1B),
        ),
      );
    }
  }

  InputDecoration _decoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
      prefixIcon: Icon(icon, color: AppColors.moss),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      border: border(Colors.grey.shade300),
      enabledBorder: border(Colors.grey.shade200),
      focusedBorder: border(AppColors.moss, 1.8),
    );
  }

  static const TextStyle _labelStyle = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w700,
    color: Color(0xFF374151),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHero(),
              // Lembar formulir naik menimpa bagian bawah header.
              Transform.translate(
                offset: const Offset(0, -30),
                child: _buildForm(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Stack(
      children: [
        const Positioned.fill(child: AuroraBackground()),
        const Positioned.fill(child: LeafField(count: 9)),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 58),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Reveal(
                  from: const Offset(0, 0.3),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.14),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                        ),
                        child: const Icon(Icons.eco_rounded, color: AppColors.lime, size: 28),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'TaniYuk',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                const Reveal(
                  delay: Duration(milliseconds: 120),
                  child: Text(
                    'Selamat Datang Kembali!',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Reveal(
                  delay: Duration(milliseconds: 220),
                  child: Text(
                    'Masuk dan lanjutkan perjalanan bertanimu.',
                    style: TextStyle(fontSize: 14.5, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      decoration: const BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Reveal(
            delay: const Duration(milliseconds: 150),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Email atau Nomor HP', style: _labelStyle),
                const SizedBox(height: 8),
                TextField(
                  controller: _emailController,
                  textInputAction: TextInputAction.next,
                  decoration: _decoration(
                    hint: 'contoh@email.com atau 08123456789',
                    icon: Icons.person_outline,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Reveal(
            delay: const Duration(milliseconds: 230),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Kata Sandi', style: _labelStyle),
                const SizedBox(height: 8),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    if (!_isLoading) _onLogin();
                  },
                  decoration: _decoration(
                    hint: 'Minimal 6 karakter',
                    icon: Icons.lock_outline,
                    suffix: IconButton(
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          key: ValueKey<bool>(_obscurePassword),
                          color: Colors.grey,
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Instruksi pemulihan sandi telah dikirim.')),
                      );
                    },
                    child: const Text(
                      'Lupa kata sandi?',
                      style: TextStyle(
                        color: AppColors.moss,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Reveal(
            delay: const Duration(milliseconds: 320),
            child: Column(
              children: [
                _loginButton(),
                const SizedBox(height: 12),
                _demoButton(),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Reveal(
            delay: const Duration(milliseconds: 400),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Divider(color: Colors.grey.shade300)),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12.0),
                      child: Text(
                        'atau masuk dengan',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                    Expanded(child: Divider(color: Colors.grey.shade300)),
                  ],
                ),
                const SizedBox(height: 18),
                _googleButton(),
              ],
            ),
          ),
          const SizedBox(height: 26),
          Reveal(
            delay: const Duration(milliseconds: 480),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Belum punya akun? ',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
                ),
                Pressable(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const RegisterScreen()),
                    );
                  },
                  scale: 0.94,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Daftar sekarang',
                      style: TextStyle(
                        color: AppColors.moss,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _loginButton() {
    return Pressable(
      onTap: _isLoading ? null : _onLogin,
      scale: 0.97,
      child: AnimatedOpacity(
        opacity: _isLoading ? 0.8 : 1,
        duration: const Duration(milliseconds: 200),
        child: Container(
          height: 54,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [AppColors.forestMid, AppColors.moss],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.forestMid.withValues(alpha: 0.30),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _isLoading
                ? const SizedBox(
                    key: ValueKey('loading'),
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Text(
                    'Masuk',
                    key: ValueKey('label'),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _demoButton() {
    return Pressable(
      onTap: _onDemoLogin,
      scale: 0.97,
      child: Container(
        height: 50,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.mint.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.moss, width: 1.2),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_pin_circle_rounded, color: AppColors.moss, size: 22),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Masuk sebagai Akun Demo (Petani Surabaya)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.moss,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _googleButton() {
    return Pressable(
      onTap: _isLoading ? null : _onGoogleLogin,
      scale: 0.97,
      child: Container(
        height: 50,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: AppShadows.card,
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.g_mobiledata, size: 32, color: Colors.red),
            SizedBox(width: 4),
            Text(
              'Google',
              style: TextStyle(
                color: Color(0xFF374151),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
