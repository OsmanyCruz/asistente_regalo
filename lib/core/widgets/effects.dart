import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/art.dart';
import '../theme/app_colors.dart';
import '../theme/responsive.dart';

const _confettiColors = [
  AppColors.red,
  AppColors.gold,
  AppColors.green,
  AppColors.pink,
  AppColors.ice,
  AppColors.lilac,
];

/// Confeti. [burst]: explosión única desde abajo. Si no, lluvia continua.
class Confetti extends StatefulWidget {
  const Confetti({super.key, this.burst = true, this.count = 90});
  final bool burst;
  final int count;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.burst ? 3200 : 12000),
  );
  late final List<List<double>> _p = () {
    final r = math.Random(widget.burst ? 3 : 8);
    return List.generate(
      math.min(widget.count, 120),
      (_) => List.generate(7, (_) => r.nextDouble()),
    );
  }();

  @override
  void initState() {
    super.initState();
    widget.burst ? _c.forward() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ConfettiPainter(_c, _p, widget.burst, context.scale),
      ),
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.anim, this.p, this.burst, this.scale)
    : super(repaint: anim);
  final Animation<double> anim;
  final List<List<double>> p;
  final bool burst;
  final double scale;

  @override
  void paint(Canvas canvas, Size s) {
    final paint = Paint();
    final t = anim.value;
    final secs = t * (burst ? 3.2 : 12);
    for (var i = 0; i < p.length; i++) {
      final q = p[i];
      double x, y, alpha = 1;
      if (burst) {
        final ang = -math.pi / 2 + (q[0] - 0.5) * 2.2;
        final v = (0.55 + q[1] * 0.7) * s.height * 1.25;
        x = s.width * (0.2 + 0.6 * q[2]) + math.cos(ang) * v * secs * 0.5;
        y =
            s.height +
            math.sin(ang) * v * secs +
            0.5 * s.height * 1.3 * secs * secs;
        alpha = (1 - t * t).clamp(0, 1).toDouble();
      } else {
        final speed = 0.6 + q[1];
        y = ((q[2] + secs * speed / 9) % 1.0) * (s.height + 40) - 20;
        x =
            q[0] * s.width +
            math.sin(secs * (1 + q[3]) + q[4] * 6) * 24 * scale;
      }
      final size = (6 + q[5] * 9) * scale;
      paint.color = _confettiColors[i % _confettiColors.length].withValues(
        alpha: alpha,
      );
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(secs * (2 + q[6] * 5) + q[3] * 6);
      canvas.scale(1, math.cos(secs * 4 + q[4] * 6).abs() * 0.8 + 0.2);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: size, height: size * 0.55),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}

/// Partículas ilustradas que suben (corazones, estrellas…).
class FloatingArt extends StatefulWidget {
  const FloatingArt({
    super.key,
    this.art = Art.heart,
    this.count = 18,
    this.rise = true,
  });
  final Art art;
  final int count;
  final bool rise;

  @override
  State<FloatingArt> createState() => _FloatingArtState();
}

class _FloatingArtState extends State<FloatingArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();
  late final List<List<double>> _p = () {
    final r = math.Random(5);
    return List.generate(
      widget.count,
      (_) => List.generate(5, (_) => r.nextDouble()),
    );
  }();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _FloatPainter(_c, _p, widget.art, widget.rise, context.scale),
      ),
    ),
  );
}

class _FloatPainter extends CustomPainter {
  _FloatPainter(this.anim, this.p, this.art, this.rise, this.scale)
    : super(repaint: anim);
  final Animation<double> anim;
  final List<List<double>> p;
  final Art art;
  final bool rise;
  final double scale;

  @override
  void paint(Canvas canvas, Size s) {
    final secs = anim.value * 12;
    for (final q in p) {
      final cycles = 1 + (q[1] * 2).floor();
      final prog = (q[2] + anim.value * cycles) % 1.0;
      final y = rise
          ? s.height * (1.1 - prog * 1.25)
          : s.height * (prog * 1.2 - 0.1);
      final x = q[0] * s.width + math.sin(secs * 0.8 + q[3] * 6) * 22 * scale;
      final size = (22 + q[4] * 36) * scale;
      final a = (math.sin(prog * math.pi)).clamp(0, 1).toDouble();
      canvas.saveLayer(
        Rect.fromCenter(
          center: Offset(x, y),
          width: size * 2,
          height: size * 2,
        ),
        Paint()..color = Colors.white.withValues(alpha: a * 0.85),
      );
      paintArt(
        art,
        canvas,
        Rect.fromCenter(center: Offset(x, y), width: size, height: size),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FloatPainter old) => false;
}

/// Destello giratorio de fondo (rayos de luz suaves).
class SunRays extends StatefulWidget {
  const SunRays({super.key, this.color = AppColors.gold});
  final Color color;

  @override
  State<SunRays> createState() => _SunRaysState();
}

class _SunRaysState extends State<SunRays> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => CustomPaint(
          size: Size.infinite,
          painter: _RaysPainter(_c.value, widget.color),
        ),
      ),
    ),
  );
}

class _RaysPainter extends CustomPainter {
  _RaysPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.longestSide;
    final p = Paint()..color = color.withValues(alpha: 0.09);
    for (var i = 0; i < 12; i++) {
      final a = t * 2 * math.pi + i * math.pi / 6;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r)
        ..lineTo(c.dx + math.cos(a + 0.12) * r, c.dy + math.sin(a + 0.12) * r)
        ..close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.t != t;
}
