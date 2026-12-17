import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Radar animado: anillos, barrido giratorio, puntos luminosos y objetivo final.
class AnimatedRadar extends StatefulWidget {
  const AnimatedRadar({super.key, required this.found, this.size = 360});
  final bool found;
  final double size;

  @override
  State<AnimatedRadar> createState() => _AnimatedRadarState();
}

class _AnimatedRadarState extends State<AnimatedRadar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.square(widget.size),
      painter: _RadarPainter(_c, widget.found),
    ),
  );
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.anim, this.found) : super(repaint: anim);
  final Animation<double> anim;
  final bool found;

  static final _blips = () {
    final r = math.Random(12);
    return List.generate(
      9,
      (_) => [
        r.nextDouble() * 2 * math.pi,
        0.2 + r.nextDouble() * 0.72,
        r.nextDouble(),
      ],
    );
  }();

  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final R = s.shortestSide / 2;
    final col = found ? AppColors.gold : AppColors.green;
    c.drawCircle(
      ctr,
      R,
      Paint()..color = const Color(0xFF04140F).withValues(alpha: 0.85),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = col.withValues(alpha: 0.5);
    for (var i = 1; i <= 4; i++) {
      c.drawCircle(ctr, R * i / 4, line);
    }
    c.drawLine(Offset(ctr.dx - R, ctr.dy), Offset(ctr.dx + R, ctr.dy), line);
    c.drawLine(Offset(ctr.dx, ctr.dy - R), Offset(ctr.dx, ctr.dy + R), line);
    final a = anim.value * 2 * math.pi;
    // barrido
    c.saveLayer(Rect.fromCircle(center: ctr, radius: R), Paint());
    c.drawCircle(
      ctr,
      R,
      Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: 2 * math.pi,
          colors: [col.withValues(alpha: 0), col.withValues(alpha: 0.55)],
          stops: const [0.72, 1],
          transform: GradientRotation(a - 2 * math.pi * 0.0),
        ).createShader(Rect.fromCircle(center: ctr, radius: R)),
    );
    c.restore();
    c.drawLine(
      ctr,
      ctr + Offset(math.cos(a), math.sin(a)) * R,
      Paint()
        ..strokeWidth = 3
        ..color = col,
    );
    // puntos que se encienden al pasar el barrido
    for (final b in _blips) {
      var d = (a - b[0]) % (2 * math.pi);
      if (d < 0) d += 2 * math.pi;
      final alpha = (1 - d / (2 * math.pi)).clamp(0, 1).toDouble();
      final p = ctr + Offset(math.cos(b[0]), math.sin(b[0])) * R * b[1];
      c.drawCircle(p, R * 0.03, Paint()..color = col.withValues(alpha: alpha));
      c.drawCircle(
        p,
        R * 0.07,
        Paint()..color = col.withValues(alpha: alpha * 0.2),
      );
    }
    if (found) {
      final pulse = (math.sin(anim.value * 2 * math.pi * 3) + 1) / 2;
      final target = ctr + Offset(R * 0.28, -R * 0.22);
      c.drawCircle(
        target,
        R * (0.08 + 0.08 * pulse),
        Paint()..color = AppColors.gold.withValues(alpha: 0.35),
      );
      c.drawCircle(target, R * 0.05, Paint()..color = AppColors.gold);
      c.drawCircle(
        target,
        R * 0.12,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColors.gold,
      );
    }
    c.drawCircle(
      ctr,
      R,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = col,
    );
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.found != found;
}
