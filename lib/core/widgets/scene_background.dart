import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/responsive.dart';

enum BgStyle { night, magic, security, scanner, finale, alert }

/// Fondo navideño con degradados, estrellas, luces y nieve.
/// Una sola animación de 30 s (periódica) alimenta todas las capas.
class SceneBackground extends StatefulWidget {
  const SceneBackground({
    super.key,
    this.style = BgStyle.night,
    this.snow = true,
    this.lights = false,
    this.stars = true,
    this.gradient = true,
    this.child,
  });

  final BgStyle style;
  final bool snow;
  final bool lights;
  final bool stars;
  final bool gradient;
  final Widget? child;

  @override
  State<SceneBackground> createState() => _SceneBackgroundState();
}

class _SceneBackgroundState extends State<SceneBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _BgPainter(
              _c,
              widget.style,
              widget.snow,
              widget.lights,
              widget.stars,
              widget.gradient,
              scale,
            ),
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

const _gradients = {
  BgStyle.night: [Color(0xFF0B1230), Color(0xFF172750), Color(0xFF2B2F7E)],
  BgStyle.magic: [Color(0xFF1A1050), Color(0xFF4B2BA0), Color(0xFF8B4FD0)],
  BgStyle.security: [Color(0xFF061833), Color(0xFF0E3563), Color(0xFF14527F)],
  BgStyle.scanner: [Color(0xFF05122B), Color(0xFF0A2A4C), Color(0xFF0B4A5C)],
  BgStyle.finale: [Color(0xFF1B1048), Color(0xFF5B2A80), Color(0xFFD9824F)],
  BgStyle.alert: [Color(0xFF2A0F2E), Color(0xFF4C1740), Color(0xFF7A2038)],
};

class _BgPainter extends CustomPainter {
  _BgPainter(
    this.anim,
    this.style,
    this.snow,
    this.lights,
    this.stars,
    this.gradient,
    this.scale,
  ) : super(repaint: anim);

  final Animation<double> anim;
  final BgStyle style;
  final bool snow;
  final bool lights;
  final bool stars;
  final bool gradient;
  final double scale;

  static final List<List<double>> _stars = _gen(70, 11, 5);
  static final List<List<double>> _flakes = _gen(70, 23, 6);

  /// [x, y, a, b, c] deterministas.
  static List<List<double>> _gen(int n, int seed, int k) {
    final r = math.Random(seed);
    return List.generate(n, (_) => List.generate(k, (_) => r.nextDouble()));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ph = anim.value;
    final rect = Offset.zero & size;
    final g = _gradients[style]!;
    if (gradient) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: g,
          ).createShader(rect),
      );
      // resplandores ambientales
      _glow(
        canvas,
        size,
        Offset(size.width * 0.2, size.height * 0.85),
        size.width * 0.5,
        g[2].withValues(alpha: 0.35),
      );
      _glow(
        canvas,
        size,
        Offset(size.width * 0.85, size.height * 0.2),
        size.width * 0.4,
        const Color(0xFFB497FF).withValues(alpha: 0.18),
      );
    }
    if (gradient && (style == BgStyle.security || style == BgStyle.scanner)) {
      _grid(canvas, size, ph);
    }
    if (stars) _drawStars(canvas, size, ph);
    if (snow) _drawSnow(canvas, size, ph);
    if (lights) _drawLights(canvas, size, ph);
  }

  void _glow(Canvas c, Size s, Offset center, double r, Color col) {
    c.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(colors: [col, col.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: center, radius: r)),
    );
  }

  void _grid(Canvas c, Size s, double ph) {
    final p = Paint()
      ..color = const Color(0xFF9DEAFF).withValues(alpha: 0.07)
      ..strokeWidth = 1;
    final step = 48 * scale;
    final off = (ph * 30 * step) % step;
    for (var x = -off; x < s.width; x += step) {
      c.drawLine(Offset(x, 0), Offset(x, s.height), p);
    }
    for (var y = off; y < s.height; y += step) {
      c.drawLine(Offset(0, y), Offset(s.width, y), p);
    }
  }

  void _drawStars(Canvas c, Size s, double ph) {
    final p = Paint();
    for (var i = 0; i < _stars.length; i++) {
      final st = _stars[i];
      final tw =
          0.5 + 0.5 * math.sin(2 * math.pi * (ph * (3 + (i % 5)) + st[2]));
      p.color = Colors.white.withValues(alpha: 0.25 + 0.65 * tw);
      c.drawCircle(
        Offset(st[0] * s.width, st[1] * s.height * 0.8),
        (0.8 + st[3] * 1.8) * scale,
        p,
      );
    }
  }

  void _drawSnow(Canvas c, Size s, double ph) {
    final p = Paint();
    for (var i = 0; i < _flakes.length; i++) {
      final f = _flakes[i];
      final cycles = 3 + (f[3] * 6).floor();
      final y = (f[1] + ph * cycles) % 1.0;
      final x =
          f[0] + math.sin(2 * math.pi * (ph * (2 + (i % 3)) + f[2])) * 0.015;
      final r = (1.4 + f[4] * 3.2) * scale;
      p.color = Colors.white.withValues(alpha: 0.35 + 0.55 * f[4]);
      c.drawCircle(Offset((x % 1.0) * s.width, y * (s.height + 20) - 10), r, p);
    }
  }

  void _drawLights(Canvas c, Size s, double ph) {
    const cols = [
      Color(0xFFED425A),
      Color(0xFFFFCB57),
      Color(0xFF19BD87),
      Color(0xFF9DEAFF),
      Color(0xFFFF80BC),
    ];
    final wire = Paint()
      ..color = const Color(0xFF0B0F24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * scale;
    final seg = math.max(3, (s.width / (150 * scale)).round());
    final path = Path()..moveTo(0, 0);
    final segW = s.width / seg;
    final sag = 34 * scale;
    for (var i = 0; i < seg; i++) {
      path.quadraticBezierTo(segW * i + segW / 2, sag * 2, segW * (i + 1), 0);
    }
    c.drawPath(path, wire);
    final metrics = path.computeMetrics().toList();
    var idx = 0;
    for (final m in metrics) {
      final n = (m.length / (46 * scale)).floor();
      for (var i = 1; i < n; i++) {
        final t = m.getTangentForOffset(m.length * i / n);
        if (t == null) continue;
        final col = cols[idx % cols.length];
        final on = 0.55 + 0.45 * math.sin(2 * math.pi * (ph * 6 + idx * 0.23));
        final pos = t.position;
        c.drawCircle(
          pos.translate(0, 8 * scale),
          15 * scale,
          Paint()..color = col.withValues(alpha: 0.18 * on),
        );
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: pos.translate(0, 8 * scale),
              width: 8 * scale,
              height: 12 * scale,
            ),
            Radius.circular(4 * scale),
          ),
          Paint()..color = col.withValues(alpha: 0.55 + 0.45 * on),
        );
        idx++;
      }
    }
  }

  @override
  bool shouldRepaint(_BgPainter old) =>
      old.style != style ||
      old.snow != snow ||
      old.lights != lights ||
      old.stars != stars ||
      old.gradient != gradient ||
      old.scale != scale;
}
