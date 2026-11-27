import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const String _word = 'TaniYuk';

  // Satu momen intro yang berurutan: logo, nama, tagline, foto, tombol.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  // Gerak pelan yang terus berulang setelah intro (foto melayang, zoom).
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  // Cincin yang memancar dari logo.
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  late final Animation<double> _logo = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.34, curve: Curves.easeOutBack),
  );
  late final Animation<double> _tagline = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.42, 0.66, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _hero = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.50, 0.86, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _cta = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.76, 1.0, curve: Curves.easeOutCubic),
  );
  late final List<Animation<double>> _letters =
      List<Animation<double>>.generate(_word.length, (i) {
    final s = 0.14 + i * 0.045;
    return CurvedAnimation(
      parent: _intro,
      curve: Interval(s, s + 0.24, curve: Curves.easeOutBack),
    );
  });

  @override
  void initState() {
    super.initState();
    _intro.forward();
    _idle.repeat(reverse: true);
    _ring.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      _idle.stop();
      _ring.stop();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _idle.dispose();
    _ring.dispose();
    super.dispose();
  }

  void _start() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const OnboardingScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved =
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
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

  Widget _reveal({
    required Animation<double> anim,
    required Widget child,
    double dy = 24,
  }) {
    return AnimatedBuilder(
      animation: anim,
      child: child,
      builder: (context, child) {
        final v = anim.value;
        return Opacity(
          opacity: v.clamp(0.0, 1.0).toDouble(),
          child: Transform.translate(
            offset: Offset(0, dy * (1 - v)),
            child: child,
          ),
        );
      },
    );
  }

  Widget _logoMark() {
    return ScaleTransition(
      scale: _logo,
      child: SizedBox(
        width: 74,
        height: 74,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _ring,
              builder: (context, _) {
                final v = _ring.value;
                return Container(
                  width: 54 + 20 * v,
                  height: 54 + 20 * v,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.lime.withValues(alpha: 0.40 * (1 - v)),
                      width: 1.5,
                    ),
                  ),
                );
              },
            ),
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
              child: const Icon(
                Icons.eco_rounded,
                color: AppColors.lime,
                size: 30,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wordmark() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < _word.length; i++)
          AnimatedBuilder(
            animation: _letters[i],
            child: Text(
              _word[i],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 40,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                height: 1.1,
              ),
            ),
            builder: (context, child) {
              final v = _letters[i].value;
              return Opacity(
                opacity: v.clamp(0.0, 1.0).toDouble(),
                child: Transform.translate(
                  offset: Offset(0, 22 * (1 - v)),
                  child: child,
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _heroCard() {
    return AnimatedBuilder(
      animation: _idle,
      builder: (context, child) {
        final v = Curves.easeInOut.transform(_idle.value);
        return Transform.translate(offset: Offset(0, -6 * v), child: child);
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.40),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: AppColors.moss)),
              // Zoom sangat pelan pada foto.
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _idle,
                  builder: (context, child) {
                    final v = Curves.easeInOut.transform(_idle.value);
                    return Transform.scale(scale: 1.0 + 0.07 * v, child: child);
                  },
                  child: Image.network(
                    'https://images.unsplash.com/photo-1500937386664-56d1dfef3854?w=800',
                    fit: BoxFit.cover,
                    frameBuilder: (context, child, frame, wasSync) =>
                        AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 600),
                      child: child,
                    ),
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Icon(
                        Icons.landscape_rounded,
                        color: AppColors.lime,
                        size: 70,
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
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.82),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 20,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lime,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.spa_rounded,
                              size: 13, color: AppColors.forestMid),
                          SizedBox(width: 5),
                          Text(
                            'Tumbuh Bersama, Panen Sejahtera',
                            style: TextStyle(
                              color: AppColors.forestMid,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Kelola Lahan, Pantau Pasar, & Kembangkan Usaha Tanimu',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ctaButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: GlowPulse(
        color: AppColors.lime,
        borderRadius: BorderRadius.circular(20),
        child: Pressable(
          onTap: _start,
          scale: 0.97,
          child: Container(
            height: 58,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [Colors.white, Color(0xFFE9FBD9)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Mulai Sekarang',
                  style: TextStyle(
                    color: AppColors.forestMid,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedBuilder(
                  animation: _idle,
                  builder: (context, child) {
                    final v = Curves.easeInOut.transform(_idle.value);
                    return Transform.translate(
                      offset: Offset(5 * v, 0),
                      child: child,
                    );
                  },
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.forestMid,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.forest,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            const Positioned.fill(child: AuroraBackground()),
            const Positioned.fill(child: LeafField(count: 14)),
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 26),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _logoMark(),
                      const SizedBox(width: 8),
                      _wordmark(),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _reveal(
                    anim: _tagline,
                    dy: 12,
                    child: const Text(
                      'Mitra Digital Pertanian Indonesia',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Expanded(
                    child: _reveal(
                      anim: _hero,
                      dy: 40,
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final h = box.maxHeight.isFinite
                              ? box.maxHeight.clamp(150.0, 340.0).toDouble()
                              : 300.0;
                          return Center(
                            child: SizedBox(
                              height: h,
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 24),
                                child: _heroCard(),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _reveal(anim: _cta, dy: 30, child: _ctaButton()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
