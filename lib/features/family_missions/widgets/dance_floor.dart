import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Pista de baile estilo discoteca navideña: ecualizadores, luces de colores
/// que cambian suavemente, estrellas y notas. Todo sin destellos bruscos.
class DanceFloor extends StatelessWidget {
  const DanceFloor({super.key, required this.t});

  /// Segundos transcurridos.
  final double t;

  static const _palette = [
    Color(0xFFFF4FA3),
    Color(0xFF8E5BFF),
    Color(0xFF38D9FF),
    Color(0xFFFFD84D),
  ];

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _FloorPainter(t), size: Size.infinite);
}

class _FloorPainter extends CustomPainter {
  _FloorPainter(this.t);
  final double t;

  Color _c(double k) {
    const p = DanceFloor._palette;
    final x = (k % p.length + p.length) % p.length;
    final i = x.floor();
    return Color.lerp(p[i], p[(i + 1) % p.length], x - i)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // focos suaves que barren la pista
    for (var i = 0; i < 3; i++) {
      final cx = w * (0.5 + 0.38 * math.sin(t * 0.7 + i * 2.1));
      canvas.drawCircle(
        Offset(cx, h * 0.55),
        h * 0.55,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  _c(t * 0.5 + i).withValues(alpha: 0.38),
                  Colors.transparent,
                ],
              ).createShader(
                Rect.fromCircle(center: Offset(cx, h * 0.55), radius: h * 0.55),
              ),
      );
    }
    // ecualizadores
    const bars = 22;
    final bw = w / (bars * 1.5);
    for (var i = 0; i < bars; i++) {
      final amp =
          0.35 +
          0.65 *
              (0.5 + 0.5 * math.sin(t * 5 + i * 0.9)) *
              (0.6 + 0.4 * math.sin(t * 2.3 + i * 0.37));
      final bh = h * 0.3 * amp;
      final x = w * (i + 0.5) / bars - bw / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, h - bh, bw, bh),
          Radius.circular(bw / 2),
        ),
        Paint()..color = _c(t * 0.8 + i * 0.2).withValues(alpha: 0.75),
      );
    }
    // estrellas y notas
    for (var i = 0; i < 16; i++) {
      final fx = (i * 0.173 + 0.05) % 1.0;
      final fy = ((t * 0.08 * (0.5 + (i % 4) * 0.25)) + i * 0.31) % 1.0;
      final o = Offset(w * fx + math.sin(t + i) * 14, h * (1 - fy));
      if (i.isEven) {
        _star(canvas, o, 9 + 4 * math.sin(t * 3 + i), _c(i * 0.7 + t * 0.3));
      } else {
        final tp = TextPainter(
          text: TextSpan(
            text: i % 3 == 0 ? '♪' : '♫',
            style: TextStyle(
              fontSize: 34,
              color: _c(i * 0.5 + t * 0.4).withValues(alpha: 0.9),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, o);
      }
    }
  }

  void _star(Canvas canvas, Offset c, double r, Color col) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = c + Offset(math.cos(a), math.sin(a)) * rad;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = col.withValues(alpha: 0.9));
  }

  @override
  bool shouldRepaint(_FloorPainter old) => old.t != t;
}

/// Cartel «¡AGUSTINA & JAVI!» con estilo de grupo de K-pop (sin imágenes de
/// artistas reales).
class BandPoster extends StatelessWidget {
  const BandPoster({super.key, required this.text, this.size = 64});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      gradient: const LinearGradient(
        colors: [Color(0xFFFF4FA3), Color(0xFF8E5BFF), Color(0xFF38D9FF)],
      ),
      border: Border.all(color: Colors.white, width: 4),
      boxShadow: [
        BoxShadow(
          color: AppColors.magic.withValues(alpha: 0.6),
          blurRadius: 30,
        ),
      ],
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          decoration: TextDecoration.none,
        ),
      ),
    ),
  );
}
