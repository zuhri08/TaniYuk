import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// ============================================================
//  PUSTAKA EFEK TANIYUK
//  Semua efek memakai Flutter bawaan (tanpa paket tambahan) dan
//  berhenti bergerak kalau pengguna mematikan animasi di sistem.
// ============================================================

/// Latar hijau dengan cahaya (aurora) yang bergerak pelan.
/// Pakai di dalam Stack: `Positioned.fill(child: AuroraBackground())`.
class AuroraBackground extends StatefulWidget {
  final List<Color> colors;
  final double intensity;

  const AuroraBackground({
    super.key,
    this.colors = const [AppColors.forest, AppColors.forestMid],
    this.intensity = 1,
  });

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => SizedBox.expand(
            child: CustomPaint(
              painter: _AuroraPainter(_c.value, widget.colors, widget.intensity),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  final double t;
  final List<Color> colors;
  final double intensity;

  _AuroraPainter(this.t, this.colors, this.intensity);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect),
    );

    void blob(
      Color color,
      double phase,
      double cx,
      double cy,
      double dx,
      double dy,
      double radius,
    ) {
      final a = t * 2 * math.pi + phase;
      final center = Offset(
        size.width * (cx + dx * math.sin(a)),
        size.height * (cy + dy * math.cos(a * 0.8)),
      );
      final r = radius * size.width;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.34 * intensity),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }

    blob(AppColors.mint, 0.0, 0.15, 0.20, 0.18, 0.08, 0.80);
    blob(AppColors.lime, 2.1, 0.92, 0.50, 0.14, 0.12, 0.60);
    blob(AppColors.moss, 4.2, 0.40, 0.95, 0.25, 0.06, 1.00);
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.t != t || old.intensity != intensity;
}

/// Daun-daun kecil yang melayang naik pelan-pelan.
class LeafField extends StatefulWidget {
  final int count;
  final Color color;

  const LeafField({super.key, this.count = 12, this.color = AppColors.lime});

  @override
  State<LeafField> createState() => _LeafFieldState();
}

class _Leaf {
  final double x;
  final double offset;
  final double size;
  final double sway;
  final int spin;
  final int speed;

  const _Leaf({
    required this.x,
    required this.offset,
    required this.size,
    required this.sway,
    required this.spin,
    required this.speed,
  });
}

class _LeafFieldState extends State<LeafField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  );
  late final List<_Leaf> _leaves;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random(11);
    _leaves = List.generate(widget.count, (i) {
      return _Leaf(
        x: rnd.nextDouble(),
        offset: rnd.nextDouble(),
        size: 7 + rnd.nextDouble() * 11,
        sway: 0.02 + rnd.nextDouble() * 0.05,
        spin: (rnd.nextBool() ? 1 : -1) * (1 + rnd.nextInt(3)),
        speed: 1 + rnd.nextInt(2),
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => SizedBox.expand(
            child: CustomPaint(
              painter: _LeafPainter(_c.value, _leaves, widget.color),
            ),
          ),
        ),
      ),
    );
  }
}

class _LeafPainter extends CustomPainter {
  final double t;
  final List<_Leaf> leaves;
  final Color color;

  _LeafPainter(this.t, this.leaves, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    for (final l in leaves) {
      final p = (t * l.speed + l.offset) % 1.0;
      final y = size.height * (1.1 - 1.2 * p);
      final x = size.width *
          (l.x + l.sway * math.sin(p * 2 * math.pi * 2 + l.offset * 6));
      final fade = math.sin(p * math.pi);
      final paint = Paint()
        ..color = color.withValues(alpha: 0.05 + 0.35 * fade);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p * math.pi * l.spin);
      final s = l.size;
      final path = Path()
        ..moveTo(0, -s)
        ..quadraticBezierTo(s * 0.9, -s * 0.2, 0, s)
        ..quadraticBezierTo(-s * 0.9, -s * 0.2, 0, -s)
        ..close();
      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_LeafPainter old) => old.t != t;
}

/// Mengecil sedikit saat ditekan, memantul kembali saat dilepas.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.95,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Muncul bertahap (memudar + naik sedikit) setelah [delay].
class Reveal extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Offset from;

  const Reveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.from = const Offset(0, 0.15),
  });

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  bool _shown = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedSlide(
      offset: _shown ? Offset.zero : widget.from,
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: _shown ? 1 : 0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Kartu kaca: latar buram + lapisan putih tipis + tepi bercahaya.
/// Paling bagus di atas [AuroraBackground].
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final double opacity;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 26,
    this.blur = 18,
    this.opacity = 0.12,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: r,
            color: Colors.white.withValues(alpha: opacity),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.22),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SlideGradient extends GradientTransform {
  final double slide;
  const _SlideGradient(this.slide);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slide, 0, 0);
  }
}

/// Efek kerangka memuat (skeleton). Bentuk-bentuk di dalam [child]
/// harus berwarna putih solid; efek ini yang mewarnainya.
class Shimmer extends StatefulWidget {
  final Widget child;
  final Color base;
  final Color highlight;

  const Shimmer({
    super.key,
    required this.child,
    this.base = const Color(0x1FFFFFFF),
    this.highlight = const Color(0x59FFFFFF),
  });

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          colors: [widget.base, widget.highlight, widget.base],
          stops: const [0.25, 0.5, 0.75],
          transform: _SlideGradient(-1 + 2 * _c.value),
        ).createShader(bounds),
        child: child,
      ),
    );
  }
}

/// Angka yang berhitung naik dari 0 sampai [value].
class CountUp extends StatelessWidget {
  final double value;
  final int decimals;
  final String suffix;
  final TextStyle? style;
  final Duration duration;

  const CountUp({
    super.key,
    required this.value,
    this.decimals = 0,
    this.suffix = '',
    this.style,
    this.duration = const Duration(milliseconds: 1100),
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text('${value.toStringAsFixed(decimals)}$suffix', style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) =>
          Text('${v.toStringAsFixed(decimals)}$suffix', style: style),
    );
  }
}

/// Bayangan yang berdenyut pelan di sekeliling [child] (untuk tombol utama).
class GlowPulse extends StatefulWidget {
  final Widget child;
  final Color color;
  final BorderRadius borderRadius;

  const GlowPulse({
    super.key,
    required this.child,
    this.color = AppColors.lime,
    required this.borderRadius,
  });

  @override
  State<GlowPulse> createState() => _GlowPulseState();
}

class _GlowPulseState extends State<GlowPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final v = Curves.easeInOut.transform(_c.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.18 + 0.30 * v),
                blurRadius: 14 + 18 * v,
                spreadRadius: 2 * v,
              ),
            ],
          ),
          child: child,
        );
      },
    );
  }
}

/// Titik kecil dengan cincin yang memancar (penanda "live" / notifikasi).
class PulseDot extends StatefulWidget {
  final Color color;
  final double size;

  const PulseDot({super.key, required this.color, this.size = 8});

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 3,
      height: s * 3,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final v = _c.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: s * (1 + 2 * v),
                height: s * (1 + 2 * v),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.5 * (1 - v)),
                ),
              ),
              Container(
                width: s,
                height: s,
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Ikon cuaca yang bergerak sesuai kondisi: matahari berputar,
/// hujan bergoyang naik-turun, awan melayang.
class WeatherGlyph extends StatefulWidget {
  final String condition;
  final double size;

  const WeatherGlyph({super.key, required this.condition, this.size = 44});

  @override
  State<WeatherGlyph> createState() => _WeatherGlyphState();
}

class _WeatherGlyphState extends State<WeatherGlyph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cond = widget.condition;
    final bool rain = cond.contains('Hujan');
    final bool cloud = !rain && cond.contains('Berawan');
    final bool fog = !rain && !cloud && cond.contains('Kabut');

    final IconData icon;
    final Color color;
    if (rain) {
      icon = Icons.water_drop_rounded;
      color = const Color(0xFF7CC7FF);
    } else if (cloud) {
      icon = Icons.cloud_queue_rounded;
      color = const Color(0xFFD7E4EE);
    } else if (fog) {
      icon = Icons.blur_on_rounded;
      color = const Color(0xFFC9D6D0);
    } else {
      icon = Icons.wb_sunny_rounded;
      color = AppColors.sun;
    }

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final a = _c.value * 2 * math.pi;
          Widget glyph = Icon(icon, color: color, size: widget.size);
          if (rain) {
            glyph = Transform.translate(
              offset: Offset(0, 4 * math.sin(a * 4)),
              child: glyph,
            );
          } else if (cloud || fog) {
            glyph = Transform.translate(
              offset: Offset(4 * math.sin(a * 2), 2 * math.cos(a * 2)),
              child: glyph,
            );
          } else {
            glyph = Transform.rotate(angle: a, child: glyph);
          }
          return DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 26,
                ),
              ],
            ),
            child: glyph,
          );
        },
      ),
    );
  }
}

/// Kilau cahaya yang menyapu [child] sesekali (untuk banner penting).
class SheenSweep extends StatefulWidget {
  final Widget child;

  const SheenSweep({super.key, required this.child});

  @override
  State<SheenSweep> createState() => _SheenSweepState();
}

class _SheenSweepState extends State<SheenSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final v = math.min(1.0, _c.value * 1.8);
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(-2.0 + 4.0 * v, -0.6),
            end: Alignment(-1.0 + 4.0 * v, 0.6),
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: 0.26),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}

/// Ikon tangan melambai: bergoyang beberapa kali saat pertama muncul.
class WavingHand extends StatefulWidget {
  final double size;
  final Color color;

  const WavingHand({super.key, this.size = 22, this.color = AppColors.sun});

  @override
  State<WavingHand> createState() => _WavingHandState();
}

class _WavingHandState extends State<WavingHand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: Icon(Icons.waving_hand_rounded, size: widget.size, color: widget.color),
      builder: (context, child) {
        final v = _c.value;
        final angle = math.sin(v * math.pi * 6) * 0.38 * (1 - v);
        return Transform.rotate(
          angle: angle,
          alignment: Alignment.bottomRight,
          child: child,
        );
      },
    );
  }
}

/// Tombol ikon bulat berlapis kaca, untuk di atas latar gelap/aurora.
class GlassIconButton extends StatelessWidget {
  final IconData icon;
  final String? tooltip;
  final VoidCallback onTap;
  final double size;

  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final button = Pressable(
      onTap: onTap,
      scale: 0.88,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.5),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
