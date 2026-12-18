import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/mission_status.dart';

/// Regalo ilustrado de una misión. Bloqueado: candado y colores apagados (sin
/// ninguna pista del contenido). Disponible: rebota y destella. Completado:
/// regalo abierto con luz dorada y verificación.
class MissionGift extends StatelessWidget {
  const MissionGift({
    super.key,
    required this.number,
    required this.status,
    required this.size,
    required this.anim,
    this.label,
    this.phase = 0,
    this.shake = 0,
  });

  final int number;
  final MissionStatus status;
  final double size;
  final Animation<double> anim;

  /// Nombre del familiar (solo si está completada).
  final String? label;

  /// Desfase para que no todos latan a la vez (0..1).
  final double phase;

  /// Pequeña sacudida al tocar una misión bloqueada (0..1).
  final double shake;

  bool get _open => status == MissionStatus.completed;
  bool get _locked => status == MissionStatus.locked;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: anim,
      builder: (_, _) {
        final t = (anim.value + phase) % 1.0;
        final bounce = (!_locked && !_open)
            ? -math.sin(t * 2 * math.pi).abs() * size * 0.12
            : 0.0;
        final sway = _locked
            ? math.sin(t * 2 * math.pi) * 0.025 +
                  math.sin(shake * 18) * 0.12 * (1 - shake)
            : 0.0;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.translate(
              offset: Offset(0, bounce),
              child: Transform.rotate(
                angle: sway,
                child: SizedBox(
                  width: size,
                  height: size,
                  child: CustomPaint(
                    painter: _GiftPainter(number: number, status: status, t: t),
                  ),
                ),
              ),
            ),
            if (_open && label != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  label!,
                  style: TextStyle(
                    fontFamily: 'Fredoka',
                    fontSize: size * 0.2,
                    fontWeight: FontWeight.w700,
                    color: AppColors.gold,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _GiftPainter extends CustomPainter {
  _GiftPainter({required this.number, required this.status, required this.t});
  final int number;
  final MissionStatus status;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final open = status == MissionStatus.completed;
    final locked = status == MissionStatus.locked;
    final body = locked
        ? const Color(0xFF4A5278)
        : open
        ? AppColors.gold
        : AppColors.red;
    final ribbon = locked ? const Color(0xFF7A83A8) : AppColors.warmWhite;
    final lid = Color.lerp(body, Colors.white, 0.12)!;

    // luz dorada y destellos
    if (open) {
      canvas.drawCircle(
        Offset(w / 2, w * 0.45),
        w * (0.55 + 0.04 * math.sin(t * 2 * math.pi)),
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  AppColors.gold.withValues(alpha: 0.55),
                  AppColors.gold.withValues(alpha: 0),
                ],
              ).createShader(
                Rect.fromCircle(
                  center: Offset(w / 2, w * 0.45),
                  radius: w * 0.6,
                ),
              ),
      );
    } else if (!locked) {
      canvas.drawCircle(
        Offset(w / 2, w * 0.55),
        w * (0.5 + 0.05 * math.sin(t * 2 * math.pi)),
        Paint()..color = AppColors.gold.withValues(alpha: 0.18),
      );
    }

    final boxRect = Rect.fromLTWH(w * 0.14, w * 0.42, w * 0.72, w * 0.46);
    final rr = RRect.fromRectAndRadius(boxRect, Radius.circular(w * 0.06));
    canvas.drawRRect(rr, Paint()..color = body);
    // cinta vertical
    canvas.drawRect(
      Rect.fromLTWH(w * 0.45, boxRect.top, w * 0.1, boxRect.height),
      Paint()..color = ribbon,
    );
    // sombra inferior
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.015
        ..color = Colors.black.withValues(alpha: 0.2),
    );

    // tapa
    canvas.save();
    if (open) {
      canvas.translate(w * 0.12, -w * 0.12);
      canvas.rotate(-0.38);
    }
    final lidRect = Rect.fromLTWH(w * 0.1, w * 0.32, w * 0.8, w * 0.14);
    canvas.drawRRect(
      RRect.fromRectAndRadius(lidRect, Radius.circular(w * 0.04)),
      Paint()..color = lid,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.45, lidRect.top, w * 0.1, lidRect.height),
      Paint()..color = ribbon,
    );
    if (!open) {
      // lazo
      final bow = Paint()..color = ribbon;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.38, w * 0.26),
          width: w * 0.24,
          height: w * 0.14,
        ),
        bow,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.62, w * 0.26),
          width: w * 0.24,
          height: w * 0.14,
        ),
        bow,
      );
      canvas.drawCircle(Offset(w / 2, w * 0.28), w * 0.05, bow);
    }
    canvas.restore();

    if (open) {
      // estrella que sale del regalo y verificación
      _star(
        canvas,
        Offset(w * 0.5, w * 0.2 - 2 * math.sin(t * 6.28)),
        w * 0.14,
      );
      final badge = Offset(w * 0.82, w * 0.5);
      canvas.drawCircle(badge, w * 0.13, Paint()..color = AppColors.green);
      final check = Path()
        ..moveTo(badge.dx - w * 0.06, badge.dy)
        ..lineTo(badge.dx - w * 0.015, badge.dy + w * 0.05)
        ..lineTo(badge.dx + w * 0.07, badge.dy - w * 0.05);
      canvas.drawPath(
        check,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.035
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white,
      );
    } else if (locked) {
      _lock(canvas, Offset(w / 2, w * 0.66), w * 0.2);
    } else {
      // número y destellos
      final tp = TextPainter(
        text: TextSpan(
          text: '$number',
          style: TextStyle(
            fontFamily: 'Fredoka',
            fontSize: w * 0.26,
            fontWeight: FontWeight.w700,
            color: AppColors.gold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(w / 2 - tp.width / 2, w * 0.64 - tp.height / 2));
      for (var i = 0; i < 4; i++) {
        final a = t * 2 * math.pi + i * math.pi / 2;
        final p = Offset(
          w / 2 + math.cos(a) * w * 0.52,
          w * 0.5 + math.sin(a) * w * 0.4,
        );
        _spark(canvas, p, w * (0.035 + 0.02 * math.sin(a * 2 + t * 6).abs()));
      }
    }
    if (locked) {
      final tp = TextPainter(
        text: TextSpan(
          text: '$number',
          style: TextStyle(
            fontFamily: 'Fredoka',
            fontSize: w * 0.14,
            fontWeight: FontWeight.w700,
            color: Colors.white.withValues(alpha: 0.55),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(w * 0.2, w * 0.45));
    }
  }

  void _lock(Canvas canvas, Offset c, double s) {
    final p = Paint()..color = const Color(0xFFE5E8F5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + Offset(0, s * 0.2),
          width: s * 1.1,
          height: s * 0.85,
        ),
        Radius.circular(s * 0.15),
      ),
      p,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: c + Offset(0, -s * 0.15),
        width: s * 0.75,
        height: s * 0.9,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.14
        ..color = const Color(0xFFE5E8F5),
    );
    canvas.drawCircle(
      c + Offset(0, s * 0.2),
      s * 0.09,
      Paint()..color = const Color(0xFF4A5278),
    );
  }

  void _spark(Canvas canvas, Offset c, double r) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.9);
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.3, c.dy - r * 0.3)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx + r * 0.3, c.dy + r * 0.3)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r * 0.3, c.dy + r * 0.3)
      ..lineTo(c.dx - r, c.dy)
      ..lineTo(c.dx - r * 0.3, c.dy - r * 0.3)
      ..close();
    canvas.drawPath(path, p);
  }

  void _star(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = c + Offset(math.cos(a), math.sin(a)) * rad;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.gold,
    );
  }

  @override
  bool shouldRepaint(_GiftPainter old) =>
      old.t != t || old.status != status || old.number != number;
}
