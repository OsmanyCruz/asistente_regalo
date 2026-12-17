import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/art/art.dart';
import 'nutella_game_controller.dart';

const _kindArt = {
  ItemKind.nutella: Art.nutella,
  ItemKind.mic: Art.mic,
  ItemKind.gamepad: Art.gamepad,
  ItemKind.star: Art.star,
  ItemKind.soap: Art.soap,
  ItemKind.shower: Art.shower,
};

Art artFor(ItemKind k) => _kindArt[k]!;

/// Arte necesario para el juego (pre-renderizado en sprites).
const gameArts = [
  Art.nutella,
  Art.mic,
  Art.gamepad,
  Art.star,
  Art.soap,
  Art.shower,
];

/// Escenario navideño en capas: cielo, montañas nevadas, casas, árboles y suelo.
class ArcadeBackdrop extends CustomPainter {
  const ArcadeBackdrop();

  @override
  void paint(Canvas c, Size s) {
    final rect = Offset.zero & s;
    c.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A1030), Color(0xFF1C2866), Color(0xFF4A3F95)],
        ).createShader(rect),
    );
    final rnd = math.Random(9);
    final star = Paint()..color = Colors.white.withValues(alpha: 0.8);
    for (var i = 0; i < 60; i++) {
      c.drawCircle(
        Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height * 0.55),
        0.8 + rnd.nextDouble() * 1.4,
        star,
      );
    }
    // luna
    final moon = Offset(s.width * 0.82, s.height * 0.2);
    c.drawCircle(
      moon,
      s.height * 0.16,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0x55FFF3C4), const Color(0x00FFF3C4)],
        ).createShader(Rect.fromCircle(center: moon, radius: s.height * 0.16)),
    );
    c.drawCircle(
      moon,
      s.height * 0.065,
      Paint()..color = const Color(0xFFFFF6D6),
    );

    final horizon = s.height * 0.78;
    _mountains(c, s, horizon, const Color(0xFF2A3780), 0.42, 5);
    _mountains(c, s, horizon, const Color(0xFF3B4BA0), 0.28, 7, seed: 3);
    // casas
    final hr = math.Random(4);
    final n = math.max(4, (s.width / 190).round());
    for (var i = 0; i < n; i++) {
      final w = s.height * (0.11 + hr.nextDouble() * 0.04);
      final x = (i + 0.3 + hr.nextDouble() * 0.4) * s.width / n;
      _house(c, Offset(x, horizon + s.height * 0.015), w, i);
    }
    // árboles
    for (var i = 0; i < n + 2; i++) {
      final h = s.height * (0.13 + hr.nextDouble() * 0.07);
      final x = (i + hr.nextDouble() * 0.9) * s.width / (n + 1);
      paintArt(
        Art.tree,
        c,
        Rect.fromLTWH(x, horizon + s.height * 0.02 - h, h * 0.72, h),
      );
    }
    // suelo nevado
    final ground = Rect.fromLTRB(0, horizon, s.width, s.height);
    c.drawRect(
      ground,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE9F1FF), Color(0xFFB2C6EE)],
        ).createShader(ground),
    );
    final lump = Path()..moveTo(0, horizon + 2);
    for (var x = 0.0; x <= s.width; x += s.width / 14) {
      lump.quadraticBezierTo(
        x + s.width / 28,
        horizon - s.height * 0.03,
        x + s.width / 14,
        horizon + 2,
      );
    }
    lump.lineTo(s.width, horizon + 12);
    lump.lineTo(0, horizon + 12);
    c.drawPath(lump, Paint()..color = const Color(0xFFF4F8FF));
  }

  void _mountains(
    Canvas c,
    Size s,
    double base,
    Color col,
    double hFrac,
    int count, {
    int seed = 1,
  }) {
    final r = math.Random(seed);
    final p = Path()..moveTo(0, base);
    final caps = <List<double>>[];
    final step = s.width / count;
    for (var i = 0; i <= count; i++) {
      final peakX = i * step + (r.nextDouble() - 0.5) * step * 0.3;
      final peakY = base - s.height * hFrac * (0.55 + r.nextDouble() * 0.45);
      p.lineTo(peakX - step * 0.5, base - s.height * 0.04);
      p.lineTo(peakX, peakY);
      caps.add([peakX, peakY, step]);
    }
    p.lineTo(s.width, base);
    p.close();
    c.drawPath(p, Paint()..color = col);
    final cap = Paint()..color = Colors.white.withValues(alpha: 0.85);
    for (final k in caps) {
      final cp = Path()
        ..moveTo(k[0], k[1])
        ..lineTo(k[0] - k[2] * 0.12, k[1] + s.height * 0.05)
        ..lineTo(k[0] - k[2] * 0.03, k[1] + s.height * 0.04)
        ..lineTo(k[0] + k[2] * 0.04, k[1] + s.height * 0.06)
        ..lineTo(k[0] + k[2] * 0.12, k[1] + s.height * 0.05)
        ..close();
      c.drawPath(cp, cap);
    }
  }

  void _house(Canvas c, Offset base, double w, int i) {
    final h = w * 0.7;
    final body = Rect.fromLTWH(base.dx, base.dy - h, w, h);
    final colors = [
      const Color(0xFFB94A5B),
      const Color(0xFF4A7FB8),
      const Color(0xFFC98A3E),
      const Color(0xFF5B9B7A),
    ];
    c.drawRect(body, Paint()..color = colors[i % colors.length]);
    final roof = Path()
      ..moveTo(body.left - w * 0.08, body.top)
      ..lineTo(body.center.dx, body.top - h * 0.6)
      ..lineTo(body.right + w * 0.08, body.top)
      ..close();
    c.drawPath(roof, Paint()..color = const Color(0xFF3B2A4F));
    c.drawPath(
      Path()
        ..moveTo(body.left - w * 0.08, body.top)
        ..lineTo(body.center.dx, body.top - h * 0.6)
        ..lineTo(body.center.dx + w * 0.1, body.top - h * 0.5)
        ..quadraticBezierTo(
          body.center.dx,
          body.top - h * 0.2,
          body.left + w * 0.1,
          body.top + 2,
        )
        ..close(),
      Paint()..color = Colors.white,
    );
    final win = Paint()..color = const Color(0xFFFFD86B);
    c.drawRect(
      Rect.fromLTWH(
        body.left + w * 0.15,
        body.top + h * 0.25,
        w * 0.22,
        w * 0.22,
      ),
      win,
    );
    c.drawRect(
      Rect.fromLTWH(
        body.right - w * 0.37,
        body.top + h * 0.25,
        w * 0.22,
        w * 0.22,
      ),
      win,
    );
    c.drawCircle(
      Offset(body.left + w * 0.26, body.top + h * 0.25 + w * 0.11),
      w * 0.2,
      Paint()..color = const Color(0x33FFD86B),
    );
    // guirnalda de luces
    for (var k = 0; k < 5; k++) {
      c.drawCircle(
        Offset(
          body.left + w * (0.1 + k * 0.2),
          body.top + 2 + math.sin(k * 1.6) * 2,
        ),
        2.2,
        Paint()
          ..color = [
            const Color(0xFFED425A),
            const Color(0xFFFFCB57),
            const Color(0xFF19BD87),
          ][k % 3],
      );
    }
  }

  @override
  bool shouldRepaint(ArcadeBackdrop old) => false;
}

/// Pinta objetos, cesta, partículas y puntuaciones flotantes.
class GamePainter extends CustomPainter {
  GamePainter(this.engine, Listenable repaint) : super(repaint: repaint);
  final NutellaEngine engine;

  static const _pc = [
    Color(0xFFFFCB57),
    Color(0xFFFF80BC),
    Color(0xFF9DEAFF),
    Color(0xFF9DEAFF),
    Color(0xFFFFFFFF),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final e = engine;
    final isz = e.itemSize;
    final paint = Paint()..filterQuality = FilterQuality.medium;
    for (final it in e.items) {
      final art = artFor(it.kind);
      final rect = Rect.fromCenter(
        center: Offset(it.x, it.y),
        width: isz,
        height: isz,
      );
      final rot = math.sin(it.age * 3 + it.id) * 0.18;
      canvas.save();
      canvas.translate(it.x, it.y);
      canvas.rotate(rot);
      canvas.translate(-it.x, -it.y);
      // sombra suave bajo el objeto para ganar volumen
      canvas.drawOval(
        rect.deflate(isz * 0.18).shift(Offset(0, isz * 0.34)),
        Paint()..color = Colors.black.withValues(alpha: 0.18),
      );
      final img = Sprites.of(art);
      if (img != null) {
        canvas.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          rect,
          paint,
        );
      } else {
        paintArt(art, canvas, rect);
      }
      canvas.restore();
    }
    // cesta
    final bw = e.basketW, bh = e.basketH;
    final br = Rect.fromLTWH(e.basketX - bw / 2, e.basketTop, bw, bh);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(e.basketX, br.bottom + 2),
        width: bw * 0.95,
        height: bh * 0.16,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.25),
    );
    paintBasket(canvas, br, 0);
    // partículas
    final pp = Paint();
    for (final p in e.particles) {
      pp.color = _pc[p.colorIndex % _pc.length].withValues(
        alpha: (p.life / 0.6).clamp(0, 1),
      );
      canvas.drawCircle(Offset(p.x, p.y), isz * 0.06, pp);
    }
    // puntuaciones flotantes
    for (final f in e.popups) {
      final a = (1 - f.age / 0.9).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: f.text,
          style: TextStyle(
            fontFamily: 'Fredoka',
            fontSize:
                isz *
                0.55 *
                (1 + 0.25 * math.sin(math.min(f.age * 8, math.pi))),
            fontVariations: const [ui.FontVariation('wght', 700)],
            color: (f.good ? const Color(0xFFFFE680) : const Color(0xFFFF7A8E))
                .withValues(alpha: a),
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.6 * a),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(f.x - tp.width / 2, f.y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(GamePainter old) => true;
}
