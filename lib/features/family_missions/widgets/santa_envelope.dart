import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/art/art.dart';
import '../../../core/theme/app_colors.dart';

/// Sobre navideño con sello de Santa. [open] va de 0 (cerrado) a 1 (abierto,
/// con la carta asomando).
class SantaEnvelope extends StatelessWidget {
  const SantaEnvelope({super.key, required this.open, this.width = 360});
  final double open;
  final double width;

  @override
  Widget build(BuildContext context) {
    final h = width * 0.68;
    return SizedBox(
      width: width,
      height: h + width * 0.4,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          CustomPaint(
            size: Size(width, h + width * 0.4),
            painter: _EnvelopePainter(open),
          ),
          if (open < 0.35)
            Positioned(
              bottom: h * 0.5 - width * 0.07,
              child: Opacity(
                opacity: (1 - open / 0.35).clamp(0.0, 1.0),
                child: Container(
                  width: width * 0.2,
                  height: width * 0.2,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.red,
                    border: Border.all(color: AppColors.gold, width: 3),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(width * 0.025),
                    child: const ArtIcon(Art.santaHat),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EnvelopePainter extends CustomPainter {
  _EnvelopePainter(this.open);
  final double open;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = w * 0.68;
    final top = size.height - h;
    final body = Rect.fromLTWH(0, top, w, h);

    // carta que asoma
    if (open > 0.3) {
      final rise = Curves.easeOutCubic.transform(
        ((open - 0.3) / 0.7).clamp(0.0, 1.0),
      );
      final sheet = Rect.fromLTWH(
        w * 0.08,
        top + h * 0.15 - rise * w * 0.38,
        w * 0.84,
        h * 0.8,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(sheet, const Radius.circular(10)),
        Paint()..color = const Color(0xFFFFF3DC),
      );
      for (var i = 0; i < 4; i++) {
        canvas.drawLine(
          Offset(sheet.left + 24, sheet.top + 28 + i * 18),
          Offset(sheet.right - 24, sheet.top + 28 + i * 18),
          Paint()
            ..strokeWidth = 3
            ..color = AppColors.gold.withValues(alpha: 0.5),
        );
      }
    }

    // sobre
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(14)),
      Paint()..color = const Color(0xFFB42B3D),
    );
    final v = Path()
      ..moveTo(0, top + 6)
      ..lineTo(w / 2, top + h * 0.62)
      ..lineTo(w, top + 6)
      ..lineTo(w, top + h)
      ..lineTo(0, top + h)
      ..close();
    canvas.drawPath(v, Paint()..color = const Color(0xFFD13B4F));
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(14)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = AppColors.gold,
    );

    // solapa
    final k = math.cos(open * math.pi); // 1 cerrada … -1 abierta
    final tip = top + h * 0.62 * k;
    final flap = Path()
      ..moveTo(0, top)
      ..lineTo(w / 2, tip)
      ..lineTo(w, top)
      ..close();
    canvas.drawPath(
      flap,
      Paint()
        ..color = k > 0 ? const Color(0xFFE24A5F) : const Color(0xFF8E1F30),
    );
    canvas.drawPath(
      flap,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.gold,
    );
  }

  @override
  bool shouldRepaint(_EnvelopePainter old) => old.open != open;
}
