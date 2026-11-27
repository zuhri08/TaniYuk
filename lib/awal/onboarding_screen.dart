import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'login_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';

class OnboardingItem {
  final String title;
  final String description;
  final String imageUrl;
  final String badgeText;
  final IconData badgeIcon;

  OnboardingItem({
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.badgeText,
    required this.badgeIcon,
  });
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  final List<OnboardingItem> _pages = [
    OnboardingItem(
      title: 'Panen Lebih Melimpah',
      description:
          'Pantau kondisi cuaca presisi dan pergerakan harga komoditas pasar terkini untuk hasil pertanian optimal.',
      imageUrl: 'https://images.unsplash.com/photo-1500382017468-9049fed747ef?w=800',
      badgeText: 'Prakiraan Cuaca & Harga Pasar',
      badgeIcon: Icons.wb_sunny_outlined,
    ),
    OnboardingItem(
      title: 'Solusi Kesehatan Tanaman',
      description:
          'Kenali hama dan diagnosa penyakit tanaman cukup dengan foto dari HP-mu. Dapatkan langkah perawatan cepat dan efektif.',
      imageUrl: 'https://images.unsplash.com/photo-1592924357228-91a4daadcfea?w=800',
      badgeText: 'Deteksi Penyakit Tanaman',
      badgeIcon: Icons.qr_code_scanner_rounded,
    ),
    OnboardingItem(
      title: 'Pasar & Komunitas Tani',
      description:
          'Terhubung dengan sesama petani, bagikan pengalaman di forum, dan jual hasil panen langsung ke HP pembeli.',
      imageUrl: 'https://images.unsplash.com/photo-1595974482597-4b8da8879bc5?w=800',
      badgeText: 'Komunitas & WhatsApp Commerce',
      badgeIcon: Icons.groups_outlined,
    ),
    OnboardingItem(
      title: 'Keuangan Tani Terencana',
      description:
          'Catat pemasukan dan pengeluaran usaha tanimu dengan mudah. Pantau keuntungan bulanan serta cetak laporan resmi kapan saja.',
      imageUrl: 'https://images.unsplash.com/photo-1554224155-8d04cb21cd6c?w=800',
      badgeText: 'Rekap Keuangan & Laporan PDF',
      badgeIcon: Icons.account_balance_wallet_outlined,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (context, animation, secondaryAnimation) => const LoginScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.04, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _next() {
    if (_currentIndex == _pages.length - 1) {
      _goToLogin();
    } else {
      HapticFeedback.selectionClick();
      _pageController.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// Selisih posisi halaman ini terhadap posisi geser saat ini
  /// (0 = tepat di tengah, negatif = di kanan, positif = di kiri).
  double _delta(int index) {
    if (_pageController.hasClients && _pageController.position.haveDimensions) {
      return (_pageController.page ?? index.toDouble()) - index;
    }
    return (_currentIndex - index).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final bool isLast = _currentIndex == _pages.length - 1;

    return Scaffold(
      backgroundColor: AppColors.forest,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            const Positioned.fill(child: AuroraBackground()),
            const Positioned.fill(child: LeafField(count: 10)),
            SafeArea(
              child: Column(
                children: [
                  _buildTopBar(isLast),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _pages.length,
                      onPageChanged: (index) {
                        setState(() {
                          _currentIndex = index;
                        });
                      },
                      itemBuilder: (context, index) {
                        final item = _pages[index];
                        return AnimatedBuilder(
                          animation: _pageController,
                          builder: (context, _) {
                            final d = _delta(index);
                            final a = d.abs().clamp(0.0, 1.0).toDouble();
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Transform.scale(
                                      scale: 1 - 0.08 * a,
                                      child: _imageCard(item, index, d),
                                    ),
                                  ),
                                  const SizedBox(height: 26),
                                  Opacity(
                                    opacity: (1 - a * 1.5).clamp(0.0, 1.0).toDouble(),
                                    child: Transform.translate(
                                      offset: Offset(-d * 70, 0),
                                      child: _textBlock(item),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildDots(),
                  const SizedBox(height: 22),
                  _buildButton(isLast),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(bool isLast) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 20, 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: const Icon(Icons.eco_rounded, color: AppColors.lime, size: 20),
          ),
          const SizedBox(width: 10),
          const Text(
            'TaniYuk',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const Spacer(),
          AnimatedOpacity(
            opacity: isLast ? 0 : 1,
            duration: const Duration(milliseconds: 250),
            child: IgnorePointer(
              ignoring: isLast,
              child: Pressable(
                onTap: _goToLogin,
                scale: 0.92,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                  ),
                  child: const Text(
                    'Lewati',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imageCard(OnboardingItem item, int index, double d) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: AppColors.moss)),
            // Foto bergeser lebih cepat dari kartunya (efek parallax).
            Positioned.fill(
              child: Transform.translate(
                offset: Offset(-d * 60, 0),
                child: Transform.scale(
                  scale: 1.25,
                  child: Image.network(
                    item.imageUrl,
                    fit: BoxFit.cover,
                    frameBuilder: (context, child, frame, wasSync) => AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 600),
                      child: child,
                    ),
                    errorBuilder: (context, error, stackTrace) => Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.forestMid, AppColors.moss],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(
                        child: Icon(item.badgeIcon, size: 64, color: AppColors.lime),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.45, 1.0],
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.75),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 16,
              left: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                ),
                child: Text(
                  '0${index + 1} / 0${_pages.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AppColors.lime,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(item.badgeIcon, size: 16, color: AppColors.forest),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.badgeText,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _textBlock(OnboardingItem item) {
    return Column(
      children: [
        Text(
          item.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          item.description,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14.5,
            color: Colors.white70,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_pages.length, (index) {
        final selected = _currentIndex == index;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            _pageController.animateToPage(
              index,
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
            );
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: selected ? 30 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: selected ? AppColors.lime : Colors.white.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildButton(bool isLast) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: GlowPulse(
        color: AppColors.lime,
        borderRadius: BorderRadius.circular(20),
        child: Pressable(
          onTap: _next,
          scale: 0.97,
          child: Container(
            height: 56,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [Colors.white, Color(0xFFE9FBD9)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(scale: anim, child: child),
              ),
              child: Row(
                key: ValueKey<bool>(isLast),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isLast ? 'Mulai Sekarang' : 'Lanjut',
                    style: const TextStyle(
                      color: AppColors.forestMid,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isLast ? Icons.rocket_launch_rounded : Icons.arrow_forward_rounded,
                    color: AppColors.forestMid,
                    size: 21,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
