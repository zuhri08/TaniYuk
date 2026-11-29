import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'taniyuk_logo_data.dart';

// ============================================================
//  LOGO TANIYUK
//
//  Logo dipotong LANGSUNG dari gambar logo asli menjadi 4 lapisan
//  transparan (huruf TY, tangan, daun, kotak-kotak kecil). Jika semua
//  lapisan ditumpuk hasilnya identik dengan gambar asli; tidak ada
//  yang digambar ulang. Lapisan inilah yang dianimasikan.
// ============================================================

double _seg(double t, double a, double b, [Curve curve = Curves.easeOutCubic]) {
  if (t <= a) return 0.0;
  if (t >= b) return 1.0;
  return curve.transform((t - a) / (b - a));
}

class _LogoBytes {
  static final Uint8List body = base64Decode(kLogoBodyB64);
  static final Uint8List hand = base64Decode(kLogoHandB64);
  static final Uint8List leaf = base64Decode(kLogoLeafB64);
  static final Uint8List pixels = base64Decode(kLogoPixelsB64);
}

/// Logo utuh (statis). Dipakai di semua tempat yang menampilkan logo.
///
/// - [plate] false : logo apa adanya dengan lebar [size] (untuk latar terang).
/// - [plate] true  : logo di atas kotak putih membulat berukuran [size] x [size]
///   (untuk latar gelap, supaya warna logo asli tetap terbaca jelas).
class TaniYukLogo extends StatelessWidget {
  final double size;
  final bool plate;

  const TaniYukLogo({super.key, this.size = 64, this.plate = false});

  static const double _aspect = kLogoCanvasW / kLogoCanvasH;

  Widget _layers(double width) {
    final height = width / _aspect;
    Widget img(Uint8List bytes) => Image.memory(
          bytes,
          width: width,
          height: height,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.high,
          gaplessPlayback: true,
          excludeFromSemantics: true,
        );
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          img(_LogoBytes.body),
          img(_LogoBytes.hand),
          img(_LogoBytes.leaf),
          img(_LogoBytes.pixels),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (!plate) {
      content = _layers(size);
    } else {
      content = Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: size * 0.20,
              offset: Offset(0, size * 0.06),
            ),
          ],
        ),
        child: _layers(size * 0.74),
      );
    }
    return Semantics(label: 'Logo TaniYuk', image: true, child: content);
  }
}

// ------------------------------------------------------------
//  DATA ANIMASI (dibuat sekali lalu disimpan)
// ------------------------------------------------------------

class _Tile {
  final Rect src;
  final Offset start;
  final double delay;
  final double rot;
  const _Tile(this.src, this.start, this.delay, this.rot);
}

class _Spark {
  final Offset start;
  final Offset end;
  final double size;
  final Color color;
  final double delay;
  final double rot;
  const _Spark(this.start, this.end, this.size, this.color, this.delay, this.rot);
}

class _LogoSprites {
  final ui.Image body;
  final ui.Image hand;
  final ui.Image leaf;
  final ui.Image pixels;
  final List<_Tile> tiles;
  final List<_Spark> sparks;

  const _LogoSprites(this.body, this.hand, this.leaf, this.pixels, this.tiles, this.sparks);

  static const Offset center = Offset(kLogoCanvasW * 0.5, kLogoCanvasH * 0.52);

  static Future<_LogoSprites>? _cache;

  static Future<_LogoSprites> load() => _cache ??= _build();

  static Future<ui.Image> _decode(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static Future<_LogoSprites> _build() async {
    final body = await _decode(_LogoBytes.body);
    final hand = await _decode(_LogoBytes.hand);
    final leaf = await _decode(_LogoBytes.leaf);
    final pixels = await _decode(_LogoBytes.pixels);

    final data = await body.toByteData(format: ui.ImageByteFormat.rawRgba);
    final bytes = data!.buffer.asUint8List();
    final w = body.width;
    final h = body.height;
    final rnd = math.Random(7);

    // Petak-petak kecil dari huruf TY: hanya petak yang berisi gambar.
    const ts = 16;
    final srcs = <Rect>[];
    double maxD = 1e-6;
    for (int y = 0; y < h; y += ts) {
      for (int x = 0; x < w; x += ts) {
        final yEnd = math.min(y + ts, h);
        final xEnd = math.min(x + ts, w);
        int maxA = 0;
        for (int yy = y; yy < yEnd; yy++) {
          int idx = (yy * w + x) * 4 + 3;
          for (int xx = x; xx < xEnd; xx++) {
            final a = bytes[idx];
            if (a > maxA) maxA = a;
            idx += 4;
          }
        }
        if (maxA > 12) {
          final r = Rect.fromLTRB(x.toDouble(), y.toDouble(), xEnd.toDouble(), yEnd.toDouble());
          final d = (r.center - center).distance;
          if (d > maxD) maxD = d;
          srcs.add(r);
        }
      }
    }
    final tiles = <_Tile>[];
    for (final r in srcs) {
      final d = (r.center - center).distance;
      final delay = 0.65 * d / maxD + 0.35 * rnd.nextDouble();
      final ang = rnd.nextDouble() * 2 * math.pi;
      final rad = rnd.nextDouble() * 46;
      tiles.add(_Tile(
        r,
        center + Offset(math.cos(ang) * rad, math.sin(ang) * rad),
        delay,
        (rnd.nextDouble() - 0.5) * 2.4,
      ));
    }

    // Kotak-kotak kecil yang melayang ke tengah; warnanya diambil dari logo itu sendiri.
    final sparks = <_Spark>[];
    for (int i = 0; i < 72; i++) {
      final ang = rnd.nextDouble() * 2 * math.pi;
      final r = (0.55 + 0.45 * rnd.nextDouble()) * 520;
      final start = center + Offset(math.cos(ang) * r, math.sin(ang) * r * 0.8);
      final end = center +
          Offset((rnd.nextDouble() - 0.5) * 60, (rnd.nextDouble() - 0.5) * 44);
      Color color = const Color(0xFF3DBE6E);
      for (int tries = 0; tries < 60; tries++) {
        final px = rnd.nextInt(w);
        final py = rnd.nextInt(h);
        final o = (py * w + px) * 4;
        if (bytes[o + 3] == 255) {
          color = Color.fromARGB(255, bytes[o], bytes[o + 1], bytes[o + 2]);
          break;
        }
      }
      sparks.add(_Spark(
        start,
        end,
        7 + rnd.nextDouble() * 13,
        color,
        rnd.nextDouble(),
        rnd.nextDouble() * 1.6,
      ));
    }

    return _LogoSprites(body, hand, leaf, pixels, tiles, sparks);
  }
}

class _LogoPainter extends CustomPainter {
  final double t;
  final _LogoSprites s;

  _LogoPainter(this.t, this.s);

  Paint _imagePaint([double alpha = 1.0, FilterQuality q = FilterQuality.high]) {
    return Paint()
      ..isAntiAlias = true
      ..filterQuality = q
      ..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0).toDouble());
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sc = size.width / kLogoCanvasW;
    canvas.save();
    canvas.scale(sc);

    const center = _LogoSprites.center;

    // 1) Cahaya lembut di titik kumpul
    final glow = math.sin(math.pi * _seg(t, 0.05, 0.40, Curves.linear)) * 0.30;
    if (glow > 0) {
      canvas.drawCircle(
        center,
        150,
        Paint()
          ..shader = ui.Gradient.radial(
            center,
            150,
            [
              AppColors.mint.withValues(alpha: glow),
              AppColors.mint.withValues(alpha: 0),
            ],
          ),
      );
    }

    // 2) Kotak-kotak kecil melayang menuju tengah
    if (t < 0.40) {
      final sp = Paint()..isAntiAlias = true;
      for (final k in s.sparks) {
        final q = _seg(t, k.delay * 0.10, k.delay * 0.10 + 0.26, Curves.easeInOutCubic);
        final a = _seg(t, k.delay * 0.10, k.delay * 0.10 + 0.06, Curves.linear) *
            (1 - _seg(t, 0.30, 0.40, Curves.linear));
        if (a <= 0) continue;
        final pos = Offset.lerp(k.start, k.end, q)!;
        final sz = k.size * (1 - 0.35 * q);
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(k.rot * (1 - q));
        sp.color = k.color.withValues(alpha: a);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: sz, height: sz),
            const Radius.circular(1.5),
          ),
          sp,
        );
        canvas.restore();
      }
    }

    // 3) Kotak-kotak menyebar dan membentuk huruf TY
    if (t >= 0.76) {
      canvas.drawImage(s.body, Offset.zero, _imagePaint());
    } else if (t > 0.30) {
      final tp = Paint()
        ..isAntiAlias = true
        ..filterQuality = FilterQuality.low;
      for (final tl in s.tiles) {
        final a0 = 0.30 + 0.20 * tl.delay;
        final p = _seg(t, a0, a0 + 0.24, Curves.easeOutCubic);
        if (p <= 0) continue;
        final pos = Offset.lerp(tl.start, tl.src.center, p)!;
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(tl.rot * (1 - p));
        canvas.scale(0.25 + 0.75 * p);
        tp.color = Color.fromRGBO(255, 255, 255, math.min(1.0, p * 4));
        canvas.drawImageRect(
          s.body,
          tl.src,
          Rect.fromCenter(
            center: Offset.zero,
            width: tl.src.width,
            height: tl.src.height,
          ),
          tp,
        );
        canvas.restore();
      }
    }

    // 4) Kotak-kotak piksel di pojok kiri atas muncul satu per satu
    if (t >= 0.90) {
      canvas.drawImage(s.pixels, Offset.zero, _imagePaint());
    } else {
      for (int i = 0; i < kLogoPixelRects.length; i++) {
        final r = kLogoPixelRects[i];
        final p = _seg(t, 0.60 + i * 0.025, 0.74 + i * 0.025, Curves.easeOutBack);
        if (p <= 0.02) continue;
        final src = Rect.fromLTWH(r[0].toDouble(), r[1].toDouble(), r[2].toDouble(), r[3].toDouble());
        final dst = Rect.fromCenter(
          center: src.center,
          width: src.width * p,
          height: src.height * p,
        );
        canvas.drawImageRect(s.pixels, src, dst, _imagePaint(p * 2));
      }
    }

    // 5) Tangan menjulur dari kiri bawah untuk memegang huruf T
    final h = _seg(t, 0.60, 0.86, Curves.easeOutCubic);
    if (h > 0) {
      final hr = kLogoHandRect;
      final pivot = Offset(hr[0] + hr[2] * 0.93, hr[1] + hr[3] * 0.97);
      canvas.save();
      canvas.translate(-70 * (1 - h), 90 * (1 - h));
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate(-0.22 * (1 - h));
      canvas.translate(-pivot.dx, -pivot.dy);
      canvas.drawImage(s.hand, Offset.zero, _imagePaint(h * 2.2));
      canvas.restore();
    }

    // 6) Daun tumbuh di atas huruf Y
    final lf = _seg(t, 0.80, 0.97, Curves.easeOutBack);
    if (lf > 0.02) {
      final lr = kLogoLeafRect;
      final pivot = Offset(lr[0] + lr[2] * 0.06, lr[1] + lr[3] * 0.94);
      canvas.save();
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate(-0.35 * (1 - math.min(lf, 1.0)));
      canvas.scale(lf);
      canvas.translate(-pivot.dx, -pivot.dy);
      canvas.drawImage(s.leaf, Offset.zero, _imagePaint(lf * 3));
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.t != t || old.s != s;
}

/// Logo beranimasi:
/// kotak-kotak kecil melayang ke tengah, lalu membentuk huruf TY,
/// tangan menjulur memegang huruf T, dan daun muncul di atas huruf Y.
class AnimatedTaniYukLogo extends StatefulWidget {
  /// Lebar logo; tingginya mengikuti perbandingan gambar asli.
  final double width;
  final Duration duration;
  final String? tagline;
  final Color taglineColor;
  final VoidCallback? onFinished;

  const AnimatedTaniYukLogo({
    super.key,
    this.width = 280,
    this.duration = const Duration(milliseconds: 2500),
    this.tagline,
    this.taglineColor = AppColors.moss,
    this.onFinished,
  });

  @override
  State<AnimatedTaniYukLogo> createState() => _AnimatedTaniYukLogoState();
}

class _AnimatedTaniYukLogoState extends State<AnimatedTaniYukLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  _LogoSprites? _sprites;
  bool _failed = false;
  bool _started = false;
  bool _reduce = false;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onFinished?.call();
    });
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
  }

  Future<void> _load() async {
    try {
      final sprites = await _LogoSprites.load();
      if (!mounted) return;
      setState(() => _sprites = sprites);
      _begin();
    } catch (_) {
      // Jika gambar gagal diproses, tampilkan logo statis dan lanjutkan.
      if (!mounted) return;
      setState(() => _failed = true);
      widget.onFinished?.call();
    }
  }

  void _begin() {
    if (_started) return;
    _started = true;
    if (_reduce) {
      _c.value = 1.0; // pengguna mematikan animasi: langsung tampil utuh
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w * kLogoCanvasH / kLogoCanvasW;

    final Widget logo;
    if (_failed) {
      logo = TaniYukLogo(size: w);
    } else if (_sprites == null) {
      logo = const SizedBox.shrink();
    } else {
      logo = AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size(w, h),
          painter: _LogoPainter(_c.value, _sprites!),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: w, height: h, child: logo),
        if (widget.tagline != null) ...[
          SizedBox(height: w * 0.08),
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final a = _sprites == null && !_failed ? 0.0 : _seg(_c.value, 0.85, 1.0, Curves.linear);
              return Opacity(
                opacity: a.clamp(0.0, 1.0).toDouble(),
                child: Text(
                  widget.tagline!,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: widget.taglineColor,
                    letterSpacing: 0.3,
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
