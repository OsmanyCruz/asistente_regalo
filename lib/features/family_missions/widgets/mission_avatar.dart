import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Avatar ilustrado y original (sin fotos): cara redonda con peinado,
/// gafas o bigote opcionales. Se puede sustituir por una foto más adelante.
class MissionAvatar extends StatelessWidget {
  const MissionAvatar({
    super.key,
    required this.size,
    this.skin = const Color(0xFFFFD2A8),
    this.hair = const Color(0xFF3B2416),
    this.long = false,
    this.mustache = false,
    this.bald = false,
    this.ring = AppColors.gold,
  });

  final double size;
  final Color skin;
  final Color hair;
  final bool long;
  final bool mustache;
  final bool bald;
  final Color ring;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _AvatarPainter(this)),
  );
}

class _AvatarPainter extends CustomPainter {
  _AvatarPainter(this.a);
  final MissionAvatar a;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6A5ACD), Color(0xFF2B2A6B)],
        ).createShader(Offset.zero & size),
    );
    final hairP = Paint()..color = a.hair;
    if (a.long) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: c + Offset(0, r * 0.15),
            width: r * 1.55,
            height: r * 1.7,
          ),
          Radius.circular(r * 0.7),
        ),
        hairP,
      );
    }
    // cuello y hombros
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, r * 1.05),
        width: r * 1.7,
        height: r * 0.9,
      ),
      Paint()..color = const Color(0xFFD94F5C),
    );
    // cara
    canvas.drawOval(
      Rect.fromCenter(center: c, width: r * 1.12, height: r * 1.3),
      Paint()..color = a.skin,
    );
    if (!a.bald) {
      final path = Path()
        ..addArc(
          Rect.fromCenter(
            center: c + Offset(0, -r * 0.1),
            width: r * 1.2,
            height: r * 1.36,
          ),
          math.pi * 1.05,
          math.pi * 0.9,
        )
        ..close();
      canvas.drawPath(path, hairP);
    } else {
      // brillito en la cabeza: puro cariño
      canvas.drawCircle(
        c + Offset(-r * 0.16, -r * 0.46),
        r * 0.07,
        Paint()..color = Colors.white.withValues(alpha: 0.8),
      );
    }
    // ojos y sonrisa
    final eye = Paint()..color = const Color(0xFF2A1A12);
    canvas.drawCircle(c + Offset(-r * 0.2, -r * 0.05), r * 0.06, eye);
    canvas.drawCircle(c + Offset(r * 0.2, -r * 0.05), r * 0.06, eye);
    final mouth = Path()
      ..moveTo(c.dx - r * 0.2, c.dy + r * 0.25)
      ..quadraticBezierTo(
        c.dx,
        c.dy + r * 0.45,
        c.dx + r * 0.2,
        c.dy + r * 0.25,
      );
    canvas.drawPath(
      mouth,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF8A3B2E),
    );
    if (a.mustache) {
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(0, r * 0.17),
          width: r * 0.5,
          height: r * 0.12,
        ),
        hairP,
      );
    }
    canvas.restore();
    canvas.drawCircle(
      c,
      r - 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = a.ring,
    );
  }

  @override
  bool shouldRepaint(_AvatarPainter old) => false;
}
