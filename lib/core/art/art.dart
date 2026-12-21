import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Ilustraciones vectoriales originales dibujadas con Canvas (sin emojis).
enum Art {
  giftBox,
  tree,
  ornament,
  candyCane,
  star,
  nutella,
  mic,
  gamepad,
  soap,
  shower,
  basket,
  trophy,
  tv,
  heart,
  fingerprint,
  shield,
  lock,
  phone,
  bell,
  clock,
  santaHat,
}

const _red = Color(0xFFED425A);
const _cream = Color(0xFFFFF9F1);

Paint _fill(Color c) => Paint()..color = c;

Shader _lin(Rect r, List<Color> colors, [bool vertical = true]) =>
    LinearGradient(
      begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
      end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
      colors: colors,
    ).createShader(r);

Shader _rad(Offset c, double r, List<Color> colors) => RadialGradient(
  center: const Alignment(-0.3, -0.4),
  colors: colors,
).createShader(Rect.fromCircle(center: c, radius: r));

void _shadow(Canvas c, Rect r, [double opacity = 0.25]) {
  c.drawOval(
    Rect.fromCenter(
      center: Offset(r.center.dx, r.bottom - r.height * 0.02),
      width: r.width * 0.7,
      height: r.height * 0.09,
    ),
    _fill(Colors.black.withValues(alpha: opacity)),
  );
}

Path starPath(
  Offset c,
  double outer,
  double inner, [
  double rot = -math.pi / 2,
]) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final r = i.isEven ? outer : inner;
    final a = rot + i * math.pi / 5;
    final pt = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
    i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
  }
  return p..close();
}

Path heartPath(Rect r) {
  final w = r.width, h = r.height;
  final p = Path()..moveTo(r.left + w / 2, r.top + h * 0.95);
  p.cubicTo(
    r.left - w * 0.2,
    r.top + h * 0.55,
    r.left + w * 0.05,
    r.top - h * 0.1,
    r.left + w / 2,
    r.top + h * 0.28,
  );
  p.cubicTo(
    r.left + w * 0.95,
    r.top - h * 0.1,
    r.left + w * 1.2,
    r.top + h * 0.55,
    r.left + w / 2,
    r.top + h * 0.95,
  );
  return p..close();
}

// ---------------------------------------------------------------- painters

void paintGiftBox(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  _shadow(c, r);
  final body = Rect.fromLTWH(
    r.left + w * 0.1,
    r.top + h * 0.38,
    w * 0.8,
    h * 0.58,
  );
  final lid = Rect.fromLTWH(
    r.left + w * 0.04,
    r.top + h * 0.27,
    w * 0.92,
    h * 0.17,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(body, Radius.circular(w * 0.04)),
    Paint()
      ..shader = _lin(body, const [
        Color(0xFFFF6B80),
        Color(0xFFC72643),
      ], false),
  );
  c.drawRect(
    Rect.fromLTWH(body.left, body.top, body.width, h * 0.04),
    _fill(Colors.black.withValues(alpha: 0.18)),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(lid, Radius.circular(w * 0.04)),
    Paint()
      ..shader = _lin(lid, const [Color(0xFFFF8597), Color(0xFFDB3552)], false),
  );
  final gold = Paint()
    ..shader = _lin(r, const [Color(0xFFFFE08A), Color(0xFFF0A92B)], false);
  final rw = w * 0.16;
  c.drawRect(
    Rect.fromLTWH(r.center.dx - rw / 2, body.top, rw, body.height),
    gold,
  );
  c.drawRect(
    Rect.fromLTWH(r.center.dx - rw / 2, lid.top, rw, lid.height),
    gold,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(
        body.left + w * 0.04,
        body.top + h * 0.08,
        w * 0.05,
        body.height * 0.6,
      ),
      Radius.circular(w),
    ),
    _fill(Colors.white.withValues(alpha: 0.25)),
  );
  final bc = Offset(r.center.dx, lid.top);
  for (final s in [-1, 1]) {
    final loop = Path()
      ..moveTo(bc.dx, bc.dy)
      ..cubicTo(
        bc.dx + s * w * 0.32,
        bc.dy - h * 0.30,
        bc.dx + s * w * 0.40,
        bc.dy + h * 0.02,
        bc.dx,
        bc.dy,
      );
    c.drawPath(loop, gold);
    c.drawPath(
      loop,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.012
        ..color = const Color(0xFFB8741A),
    );
  }
  c.drawCircle(bc, w * 0.065, gold);
  c.drawCircle(
    bc.translate(-w * 0.015, -w * 0.015),
    w * 0.02,
    _fill(Colors.white.withValues(alpha: 0.6)),
  );
}

void paintTree(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  _shadow(c, r, 0.2);
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(
        r.center.dx - w * 0.06,
        r.bottom - h * 0.16,
        w * 0.12,
        h * 0.14,
      ),
      const Radius.circular(4),
    ),
    _fill(const Color(0xFF7A4A2A)),
  );
  for (var i = 0; i < 3; i++) {
    final top = r.top + h * (0.08 + i * 0.22);
    final bw = w * (0.5 + i * 0.22);
    final p = Path()
      ..moveTo(r.center.dx, top)
      ..quadraticBezierTo(
        r.center.dx + bw * 0.25,
        top + h * 0.12,
        r.center.dx + bw / 2,
        top + h * 0.3,
      )
      ..lineTo(r.center.dx - bw / 2, top + h * 0.3)
      ..quadraticBezierTo(
        r.center.dx - bw * 0.25,
        top + h * 0.12,
        r.center.dx,
        top,
      )
      ..close();
    c.drawPath(
      p,
      Paint()
        ..shader = _lin(Rect.fromLTWH(r.left, top, w, h * 0.3), const [
          Color(0xFF2FD6A0),
          Color(0xFF0E8A63),
        ]),
    );
  }
  final rnd = math.Random(4);
  const cols = [_red, Color(0xFFFFCB57), Color(0xFF9DEAFF), Color(0xFFFF80BC)];
  for (var i = 0; i < 12; i++) {
    final y = r.top + h * (0.22 + rnd.nextDouble() * 0.58);
    final span = (y - r.top) / h * w * 0.38;
    final x = r.center.dx + (rnd.nextDouble() * 2 - 1) * span;
    c.drawCircle(Offset(x, y), w * 0.03, _fill(cols[i % cols.length]));
  }
  paintStar(
    c,
    Rect.fromCenter(
      center: Offset(r.center.dx, r.top + h * 0.05),
      width: w * 0.2,
      height: w * 0.2,
    ),
    t,
  );
}

void paintOrnament(Canvas c, Rect r, double t) {
  final cc = Offset(r.center.dx, r.center.dy + r.height * 0.08);
  final rad = r.width * 0.38;
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cc.dx, cc.dy - rad - r.height * 0.03),
        width: r.width * 0.16,
        height: r.height * 0.1,
      ),
      const Radius.circular(3),
    ),
    _fill(const Color(0xFFFFCB57)),
  );
  c.drawCircle(
    cc,
    rad,
    Paint()
      ..shader = _rad(cc, rad, const [Color(0xFFFF8A9B), Color(0xFFC21F3B)]),
  );
  c.drawArc(
    Rect.fromCircle(center: cc, radius: rad * 0.7),
    math.pi * 1.1,
    math.pi * 0.5,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rad * 0.12
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.55),
  );
  c.drawArc(
    Rect.fromCircle(center: cc, radius: rad * 0.9),
    0.3,
    2.6,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rad * 0.1
      ..color = const Color(0xFFFFCB57),
  );
}

void paintCandyCane(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  final path = Path()
    ..moveTo(r.left + w * 0.3, r.bottom - h * 0.04)
    ..lineTo(r.left + w * 0.3, r.top + h * 0.3)
    ..arcToPoint(
      Offset(r.left + w * 0.78, r.top + h * 0.3),
      radius: Radius.circular(w * 0.24),
      clockwise: true,
    );
  final sw = w * 0.2;
  c.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round
      ..color = Colors.white,
  );
  final dash = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = sw
    ..strokeCap = StrokeCap.butt
    ..color = _red;
  for (final m in path.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += sw * 1.6) {
      c.drawPath(m.extractPath(d, math.min(d + sw * 0.8, m.length)), dash);
    }
  }
}

void paintStar(Canvas c, Rect r, double t) {
  final cc = r.center;
  final outer = r.shortestSide * 0.48;
  c.drawCircle(
    cc,
    outer * 1.25,
    Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE08A).withValues(alpha: 0.45),
          const Color(0x00FFE08A),
        ],
      ).createShader(Rect.fromCircle(center: cc, radius: outer * 1.25)),
  );
  final p = starPath(cc, outer, outer * 0.5);
  c.drawPath(
    p,
    Paint()..shader = _lin(r, const [Color(0xFFFFE680), Color(0xFFF5A623)]),
  );
  c.drawPath(
    p,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = outer * 0.1
      ..color = const Color(0xFFFFF3B0),
  );
  c.drawCircle(
    cc.translate(-outer * 0.15, -outer * 0.2),
    outer * 0.12,
    _fill(Colors.white.withValues(alpha: 0.7)),
  );
}

void paintNutella(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  _shadow(c, r);
  final body = Rect.fromLTWH(
    r.left + w * 0.2,
    r.top + h * 0.2,
    w * 0.6,
    h * 0.74,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(body, Radius.circular(w * 0.1)),
    Paint()
      ..shader = _lin(body, const [
        Color(0xFF8A4B26),
        Color(0xFF3B1D0D),
      ], false),
  );
  final label = Rect.fromLTWH(
    body.left - w * 0.01,
    body.top + body.height * 0.28,
    body.width + w * 0.02,
    body.height * 0.46,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(label, Radius.circular(w * 0.04)),
    _fill(_cream),
  );
  c.drawRect(
    Rect.fromLTWH(label.left, label.top, label.width, label.height * 0.32),
    _fill(_red),
  );
  c.drawRect(
    Rect.fromLTWH(
      label.left,
      label.bottom - label.height * 0.12,
      label.width,
      label.height * 0.12,
    ),
    _fill(_red),
  );
  final hc = Offset(label.center.dx, label.top + label.height * 0.62);
  c.drawOval(
    Rect.fromCenter(center: hc, width: w * 0.2, height: w * 0.24),
    Paint()..shader = _lin(r, const [Color(0xFFD08A4E), Color(0xFF8A4B26)]),
  );
  c.drawOval(
    Rect.fromCenter(
      center: hc.translate(-w * 0.03, -w * 0.04),
      width: w * 0.05,
      height: w * 0.07,
    ),
    _fill(Colors.white.withValues(alpha: 0.5)),
  );
  final lid = Rect.fromLTWH(
    r.left + w * 0.17,
    r.top + h * 0.08,
    w * 0.66,
    h * 0.16,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(lid, Radius.circular(w * 0.05)),
    Paint()..shader = _lin(lid, const [Color(0xFF4A4A4F), Color(0xFF1F1F23)]),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(
        lid.left + w * 0.05,
        lid.top + h * 0.02,
        lid.width * 0.5,
        h * 0.03,
      ),
      const Radius.circular(3),
    ),
    _fill(Colors.white.withValues(alpha: 0.3)),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(
        body.left + w * 0.05,
        body.top + h * 0.04,
        w * 0.05,
        body.height * 0.18,
      ),
      Radius.circular(w),
    ),
    _fill(Colors.white.withValues(alpha: 0.3)),
  );
}

void paintMic(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  _shadow(c, r, 0.18);
  final handle = Path()
    ..moveTo(r.center.dx - w * 0.14, r.top + h * 0.45)
    ..lineTo(r.center.dx + w * 0.14, r.top + h * 0.45)
    ..lineTo(r.center.dx + w * 0.08, r.bottom - h * 0.05)
    ..lineTo(r.center.dx - w * 0.08, r.bottom - h * 0.05)
    ..close();
  c.drawPath(
    handle,
    Paint()
      ..shader = _lin(r, const [Color(0xFFFF9AD0), Color(0xFFB04BD8)], false),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(r.center.dx, r.top + h * 0.5),
        width: w * 0.34,
        height: h * 0.07,
      ),
      const Radius.circular(5),
    ),
    _fill(const Color(0xFFFFCB57)),
  );
  final hc = Offset(r.center.dx, r.top + h * 0.27);
  final hr = w * 0.27;
  c.drawCircle(
    hc,
    hr,
    Paint()
      ..shader = _rad(hc, hr, const [Color(0xFFEDEBFF), Color(0xFF8E86C9)]),
  );
  final grid = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.3
    ..color = const Color(0xFF5B52A3).withValues(alpha: 0.55);
  c.save();
  c.clipPath(Path()..addOval(Rect.fromCircle(center: hc, radius: hr)));
  for (var i = -4; i <= 4; i++) {
    final o = i * hr * 0.28;
    c.drawLine(
      Offset(hc.dx + o - hr, hc.dy - hr),
      Offset(hc.dx + o + hr, hc.dy + hr),
      grid,
    );
    c.drawLine(
      Offset(hc.dx + o + hr, hc.dy - hr),
      Offset(hc.dx + o - hr, hc.dy + hr),
      grid,
    );
  }
  c.restore();
  c.drawCircle(
    hc.translate(-hr * 0.35, -hr * 0.4),
    hr * 0.14,
    _fill(Colors.white.withValues(alpha: 0.7)),
  );
}

void paintGamepad(Canvas c, Rect r, double t) {
  final w = r.width;
  final cc = r.center;
  final body = Rect.fromCenter(center: cc, width: w * 0.96, height: w * 0.58);
  final p = Path()
    ..moveTo(body.left + w * 0.2, body.top)
    ..lineTo(body.right - w * 0.2, body.top)
    ..quadraticBezierTo(
      body.right,
      body.top,
      body.right - w * 0.02,
      body.top + w * 0.2,
    )
    ..quadraticBezierTo(
      body.right + w * 0.02,
      body.bottom + w * 0.02,
      body.right - w * 0.18,
      body.bottom,
    )
    ..quadraticBezierTo(
      body.right - w * 0.28,
      body.bottom,
      body.right - w * 0.34,
      body.center.dy + w * 0.12,
    )
    ..lineTo(body.left + w * 0.34, body.center.dy + w * 0.12)
    ..quadraticBezierTo(
      body.left + w * 0.28,
      body.bottom,
      body.left + w * 0.18,
      body.bottom,
    )
    ..quadraticBezierTo(
      body.left - w * 0.02,
      body.bottom + w * 0.02,
      body.left + w * 0.02,
      body.top + w * 0.2,
    )
    ..quadraticBezierTo(body.left, body.top, body.left + w * 0.2, body.top)
    ..close();
  c.drawPath(
    p.shift(Offset(0, w * 0.03)),
    _fill(Colors.black.withValues(alpha: 0.25)),
  );
  c.drawPath(
    p,
    Paint()..shader = _lin(body, const [Color(0xFF9B6BFF), Color(0xFF5128B5)]),
  );
  c.drawPath(
    p,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.015
      ..color = const Color(0xFFD8C6FF),
  );
  final dp = Offset(body.left + w * 0.24, cc.dy - w * 0.02);
  final k = w * 0.07;
  final dpad = Paint()..color = const Color(0xFF1E1240);
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: dp, width: k * 3, height: k),
      const Radius.circular(3),
    ),
    dpad,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: dp, width: k, height: k * 3),
      const Radius.circular(3),
    ),
    dpad,
  );
  final bp = Offset(body.right - w * 0.24, cc.dy - w * 0.02);
  const cols = [Color(0xFFFFCB57), _red, Color(0xFF19BD87), Color(0xFF9DEAFF)];
  final offs = [
    Offset(0, -k * 1.2),
    Offset(k * 1.2, 0),
    Offset(0, k * 1.2),
    Offset(-k * 1.2, 0),
  ];
  for (var i = 0; i < 4; i++) {
    c.drawCircle(bp + offs[i], k * 0.52, _fill(cols[i]));
    c.drawCircle(
      bp + offs[i] + Offset(-k * 0.15, -k * 0.15),
      k * 0.15,
      _fill(Colors.white.withValues(alpha: 0.6)),
    );
  }
  c.drawCircle(cc.translate(-w * 0.1, w * 0.07), k * 0.7, dpad);
  c.drawCircle(cc.translate(w * 0.1, w * 0.07), k * 0.7, dpad);
}

void paintSoap(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  c.save();
  c.translate(r.center.dx, r.center.dy);
  c.rotate(-0.25);
  final b = Rect.fromCenter(
    center: Offset.zero,
    width: w * 0.8,
    height: h * 0.5,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      b.shift(Offset(0, h * 0.03)),
      Radius.circular(h * 0.2),
    ),
    _fill(Colors.black.withValues(alpha: 0.2)),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(b, Radius.circular(h * 0.2)),
    Paint()..shader = _lin(b, const [Color(0xFFFFB8DA), Color(0xFFF06BA8)]),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(b.deflate(h * 0.07), Radius.circular(h * 0.14)),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: 0.5),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(b.left + w * 0.08, b.top + h * 0.05, w * 0.35, h * 0.05),
      const Radius.circular(4),
    ),
    _fill(Colors.white.withValues(alpha: 0.6)),
  );
  c.restore();
  for (final o in [
    [0.22, 0.2, 0.1],
    [0.34, 0.08, 0.06],
    [0.8, 0.22, 0.09],
    [0.7, 0.78, 0.07],
  ]) {
    final bc = Offset(r.left + w * o[0], r.top + h * o[1] + h * 0.1);
    c.drawCircle(
      bc,
      w * o[2],
      _fill(const Color(0xFF9DEAFF).withValues(alpha: 0.35)),
    );
    c.drawCircle(
      bc,
      w * o[2],
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.85),
    );
    c.drawCircle(
      bc.translate(-w * o[2] * 0.35, -w * o[2] * 0.35),
      w * o[2] * 0.2,
      _fill(Colors.white),
    );
  }
}

void paintShower(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(r.left + w * 0.1, r.top + h * 0.05, w * 0.1, h * 0.35),
      const Radius.circular(6),
    ),
    _fill(const Color(0xFFB6C2D9)),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(r.left + w * 0.1, r.top + h * 0.05, w * 0.55, h * 0.09),
      const Radius.circular(6),
    ),
    _fill(const Color(0xFFB6C2D9)),
  );
  final head = Path()
    ..moveTo(r.left + w * 0.5, r.top + h * 0.14)
    ..quadraticBezierTo(
      r.left + w * 0.95,
      r.top + h * 0.12,
      r.left + w * 0.98,
      r.top + h * 0.4,
    )
    ..lineTo(r.left + w * 0.3, r.top + h * 0.4)
    ..quadraticBezierTo(
      r.left + w * 0.3,
      r.top + h * 0.14,
      r.left + w * 0.5,
      r.top + h * 0.14,
    )
    ..close();
  c.drawPath(
    head,
    Paint()
      ..shader = _lin(r, const [Color(0xFFE8EEFA), Color(0xFF8795B5)], false),
  );
  final drop = _fill(const Color(0xFF4AB8FF));
  final rnd = math.Random(2);
  for (var i = 0; i < 9; i++) {
    final x = r.left + w * (0.3 + 0.1 * (i % 7)) + rnd.nextDouble() * w * 0.04;
    final y = r.top + h * (0.5 + 0.4 * ((i * 37) % 10) / 10);
    final d = Path()
      ..moveTo(x, y)
      ..quadraticBezierTo(x + w * 0.035, y + h * 0.07, x, y + h * 0.1)
      ..quadraticBezierTo(x - w * 0.035, y + h * 0.07, x, y);
    c.drawPath(d, drop);
  }
}

void paintBasket(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  final rimH = h * 0.26;
  final body = Path()
    ..moveTo(r.left + w * 0.04, r.top + rimH * 0.5)
    ..lineTo(r.right - w * 0.04, r.top + rimH * 0.5)
    ..lineTo(r.right - w * 0.15, r.bottom - h * 0.04)
    ..quadraticBezierTo(
      r.center.dx,
      r.bottom + h * 0.02,
      r.left + w * 0.15,
      r.bottom - h * 0.04,
    )
    ..close();
  c.drawOval(
    Rect.fromLTWH(r.left, r.top, w, rimH),
    _fill(const Color(0xFF3B1F10)),
  );
  c.drawPath(
    body,
    Paint()..shader = _lin(r, const [Color(0xFFD9A066), Color(0xFF8E5A2C)]),
  );
  c.save();
  c.clipPath(body);
  final weave = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = h * 0.025
    ..color = const Color(0xFF6B3F1B).withValues(alpha: 0.6);
  for (var i = 1; i < 5; i++) {
    final y = r.top + rimH * 0.5 + (h - rimH * 0.5) * i / 5;
    c.drawLine(Offset(r.left, y), Offset(r.right, y), weave);
  }
  for (var i = -6; i < 14; i++) {
    final x = r.left + w * i / 10;
    c.drawLine(Offset(x, r.top), Offset(x + w * 0.15, r.bottom), weave);
  }
  c.restore();
  c.drawArc(
    Rect.fromLTWH(r.left, r.top, w, rimH),
    0,
    math.pi,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.075
      ..strokeCap = StrokeCap.round
      ..shader = _lin(r, const [Color(0xFFF0C48A), Color(0xFFC88646)], false),
  );
  c.drawArc(
    Rect.fromLTWH(r.left, r.top, w, rimH),
    math.pi,
    math.pi,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.06
      ..color = const Color(0xFFE8B777),
  );
  final band = Rect.fromLTWH(
    r.left + w * 0.1,
    r.top + h * 0.5,
    w * 0.8,
    h * 0.13,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(band, Radius.circular(h * 0.05)),
    _fill(_red),
  );
  for (var i = 0; i < 5; i++) {
    c.drawCircle(
      Offset(band.left + band.width * (0.12 + i * 0.19), band.center.dy),
      h * 0.018,
      _fill(Colors.white.withValues(alpha: 0.8)),
    );
  }
}

void paintTrophy(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  _shadow(c, r);
  final gold = Paint()
    ..shader = _lin(r, const [Color(0xFFFFE680), Color(0xFFE59A1F)], false);
  final handle = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w * 0.06
    ..color = const Color(0xFFF0B03A);
  c.drawArc(
    Rect.fromLTWH(r.left + w * 0.02, r.top + h * 0.15, w * 0.3, h * 0.3),
    math.pi / 2,
    math.pi,
    false,
    handle,
  );
  c.drawArc(
    Rect.fromLTWH(r.right - w * 0.32, r.top + h * 0.15, w * 0.3, h * 0.3),
    -math.pi / 2,
    math.pi,
    false,
    handle,
  );
  final cup = Path()
    ..moveTo(r.left + w * 0.22, r.top + h * 0.08)
    ..lineTo(r.right - w * 0.22, r.top + h * 0.08)
    ..quadraticBezierTo(
      r.right - w * 0.2,
      r.top + h * 0.55,
      r.center.dx + w * 0.06,
      r.top + h * 0.6,
    )
    ..lineTo(r.center.dx - w * 0.06, r.top + h * 0.6)
    ..quadraticBezierTo(
      r.left + w * 0.2,
      r.top + h * 0.55,
      r.left + w * 0.22,
      r.top + h * 0.08,
    )
    ..close();
  c.drawPath(cup, gold);
  c.drawRect(
    Rect.fromLTWH(r.center.dx - w * 0.05, r.top + h * 0.58, w * 0.1, h * 0.17),
    gold,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(r.center.dx - w * 0.2, r.top + h * 0.72, w * 0.4, h * 0.1),
      const Radius.circular(6),
    ),
    gold,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(
        r.center.dx - w * 0.28,
        r.top + h * 0.82,
        w * 0.56,
        h * 0.14,
      ),
      const Radius.circular(8),
    ),
    _fill(const Color(0xFF7546D8)),
  );
  c.drawPath(
    starPath(Offset(r.center.dx, r.top + h * 0.3), w * 0.1, w * 0.045),
    _fill(Colors.white.withValues(alpha: 0.85)),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(r.left + w * 0.3, r.top + h * 0.14, w * 0.05, h * 0.3),
      Radius.circular(w),
    ),
    _fill(Colors.white.withValues(alpha: 0.35)),
  );
}

void paintTv(Canvas c, Rect r, double t) {
  final w = r.width;
  final body = Rect.fromCenter(
    center: r.center.translate(0, -w * 0.04),
    width: w * 0.92,
    height: w * 0.66,
  );
  _shadow(c, Rect.fromLTWH(r.left, body.bottom - w * 0.1, w, w * 0.4));
  final ant = Paint()
    ..color = const Color(0xFFB6C2D9)
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round;
  c.drawLine(
    Offset(r.center.dx, body.top),
    Offset(r.center.dx - w * 0.18, body.top - w * 0.14),
    ant,
  );
  c.drawLine(
    Offset(r.center.dx, body.top),
    Offset(r.center.dx + w * 0.18, body.top - w * 0.14),
    ant,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(body, Radius.circular(w * 0.08)),
    Paint()..shader = _lin(body, const [Color(0xFF4A4F78), Color(0xFF23264A)]),
  );
  final scr = body.deflate(w * 0.05);
  c.drawRRect(
    RRect.fromRectAndRadius(scr, Radius.circular(w * 0.05)),
    Paint()
      ..shader = _lin(scr, const [Color(0xFFFF80BC), Color(0xFF7546D8)], false),
  );
  final tri = Path()
    ..moveTo(scr.center.dx - w * 0.08, scr.center.dy - w * 0.11)
    ..lineTo(scr.center.dx + w * 0.13, scr.center.dy)
    ..lineTo(scr.center.dx - w * 0.08, scr.center.dy + w * 0.11)
    ..close();
  c.drawPath(tri, _fill(Colors.white));
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(r.center.dx, body.bottom + w * 0.05),
        width: w * 0.4,
        height: w * 0.06,
      ),
      const Radius.circular(5),
    ),
    _fill(const Color(0xFF23264A)),
  );
}

void paintHeart(Canvas c, Rect r, double t) {
  c.drawPath(
    heartPath(r),
    Paint()..shader = _lin(r, const [Color(0xFFFF8FB0), Color(0xFFE02A56)]),
  );
  c.drawCircle(
    Offset(r.left + r.width * 0.3, r.top + r.height * 0.3),
    r.width * 0.07,
    _fill(Colors.white.withValues(alpha: 0.6)),
  );
}

/// Huella dactilar: óvalo con crestas en arcos concéntricos (patrón de lazo),
/// un núcleo en forma de «U» invertida y crestas planas curvadas abajo.
void paintFingerprint(Canvas c, Rect r, double t) {
  final w = r.width * 0.86;
  final h = r.height * 0.98;
  final cx = r.center.dx;
  final top = r.center.dy - h / 2;
  final stroke = r.shortestSide * 0.034;
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = stroke
    ..color = Colors.white;
  final oval = Rect.fromCenter(center: r.center, width: w, height: h);
  c.save();
  c.clipPath(Path()..addOval(oval.inflate(stroke * 0.6)));
  // Crestas en arco que rodean el núcleo (de fuera hacia dentro).
  const n = 9;
  for (var i = 0; i < n; i++) {
    final k = i / (n - 1); // 0 = exterior, 1 = interior
    final rx = w * 0.5 * (1.0 - 0.88 * k);
    final ry = h * 0.52 * (1.0 - 0.80 * k);
    final cy = top + h * (0.56 + 0.06 * k);
    final path = Path();
    // arco superior desde la izquierda hasta la derecha, bajando por los lados
    final down = h * (0.30 - 0.12 * k);
    path.moveTo(cx - rx, cy + down);
    path.lineTo(cx - rx, cy);
    path.arcTo(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      math.pi,
      math.pi,
      false,
    );
    path.lineTo(cx + rx, cy + down * (0.9 + 0.1 * (i % 2)));
    c.drawPath(path, p);
  }
  // Núcleo: «U» invertida pequeña y punto.
  final core = Path()
    ..moveTo(cx - w * 0.055, top + h * 0.72)
    ..lineTo(cx - w * 0.055, top + h * 0.52)
    ..arcTo(
      Rect.fromCenter(
        center: Offset(cx, top + h * 0.52),
        width: w * 0.11,
        height: w * 0.11,
      ),
      math.pi,
      math.pi,
      false,
    )
    ..lineTo(cx + w * 0.055, top + h * 0.66);
  c.drawPath(core, p);
  // Crestas inferiores (curvas suaves bajo el lazo), con interrupciones.
  for (var i = 0; i < 4; i++) {
    final y = top + h * (0.80 + i * 0.065);
    final lw = w * (0.46 - i * 0.06);
    final gap = w * 0.06 * ((i % 2) + 1);
    final left = Path()
      ..moveTo(cx - lw, y - h * 0.02)
      ..quadraticBezierTo(cx - lw * 0.5, y + h * 0.035, cx - gap, y);
    final right = Path()
      ..moveTo(cx + gap, y)
      ..quadraticBezierTo(cx + lw * 0.55, y + h * 0.035, cx + lw, y - h * 0.02);
    c.drawPath(left, p);
    c.drawPath(right, p);
  }
  c.restore();
}

void paintShield(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  final p = Path()
    ..moveTo(r.center.dx, r.top + h * 0.02)
    ..quadraticBezierTo(
      r.right - w * 0.15,
      r.top + h * 0.12,
      r.right - w * 0.05,
      r.top + h * 0.18,
    )
    ..quadraticBezierTo(
      r.right - w * 0.04,
      r.top + h * 0.7,
      r.center.dx,
      r.bottom - h * 0.02,
    )
    ..quadraticBezierTo(
      r.left + w * 0.04,
      r.top + h * 0.7,
      r.left + w * 0.05,
      r.top + h * 0.18,
    )
    ..quadraticBezierTo(
      r.left + w * 0.15,
      r.top + h * 0.12,
      r.center.dx,
      r.top + h * 0.02,
    )
    ..close();
  c.drawPath(
    p,
    Paint()..shader = _lin(r, const [Color(0xFF6FD3FF), Color(0xFF3A5BD8)]),
  );
  c.drawPath(
    p,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..color = const Color(0xFFD4F3FF),
  );
  final chk = Path()
    ..moveTo(r.left + w * 0.3, r.top + h * 0.5)
    ..lineTo(r.left + w * 0.45, r.top + h * 0.65)
    ..lineTo(r.left + w * 0.72, r.top + h * 0.35);
  c.drawPath(
    chk,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w * 0.09
      ..color = Colors.white,
  );
}

void paintLock(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  final sh = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w * 0.12
    ..color = const Color(0xFFD6DCEB);
  c.drawArc(
    Rect.fromLTWH(r.left + w * 0.22, r.top + h * 0.04, w * 0.56, h * 0.6),
    math.pi,
    math.pi,
    false,
    sh,
  );
  c.drawLine(
    Offset(r.left + w * 0.22, r.top + h * 0.34),
    Offset(r.left + w * 0.22, r.top + h * 0.5),
    sh,
  );
  c.drawLine(
    Offset(r.left + w * 0.78, r.top + h * 0.34),
    Offset(r.left + w * 0.78, r.top + h * 0.5),
    sh,
  );
  final b = Rect.fromLTWH(
    r.left + w * 0.1,
    r.top + h * 0.42,
    w * 0.8,
    h * 0.54,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(b, Radius.circular(w * 0.12)),
    Paint()..shader = _lin(b, const [Color(0xFFFFE08A), Color(0xFFE59A1F)]),
  );
  c.drawCircle(
    Offset(b.center.dx, b.center.dy - h * 0.03),
    w * 0.08,
    _fill(const Color(0xFF6B3F1B)),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(b.center.dx, b.center.dy + h * 0.08),
        width: w * 0.06,
        height: h * 0.14,
      ),
      const Radius.circular(3),
    ),
    _fill(const Color(0xFF6B3F1B)),
  );
}

void paintPhone(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  final b = Rect.fromCenter(center: r.center, width: w * 0.5, height: h * 0.86);
  c.drawRRect(
    RRect.fromRectAndRadius(
      b.shift(Offset(0, h * 0.02)),
      Radius.circular(w * 0.1),
    ),
    _fill(Colors.black.withValues(alpha: 0.25)),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(b, Radius.circular(w * 0.1)),
    _fill(const Color(0xFF2A2F55)),
  );
  final s = b.deflate(w * 0.04);
  c.drawRRect(
    RRect.fromRectAndRadius(s, Radius.circular(w * 0.07)),
    Paint()..shader = _lin(s, const [Color(0xFF3FE0A5), Color(0xFF12906A)]),
  );
  c.drawCircle(
    s.center.translate(0, -s.height * 0.1),
    w * 0.09,
    _fill(Colors.white.withValues(alpha: 0.9)),
  );
  c.drawCircle(s.center.translate(0, s.height * 0.28), w * 0.06, _fill(_red));
}

void paintBell(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  final p = Path()
    ..moveTo(r.center.dx, r.top + h * 0.08)
    ..cubicTo(
      r.right - w * 0.2,
      r.top + h * 0.08,
      r.right - w * 0.2,
      r.top + h * 0.5,
      r.right - w * 0.08,
      r.top + h * 0.75,
    )
    ..lineTo(r.left + w * 0.08, r.top + h * 0.75)
    ..cubicTo(
      r.left + w * 0.2,
      r.top + h * 0.5,
      r.left + w * 0.2,
      r.top + h * 0.08,
      r.center.dx,
      r.top + h * 0.08,
    )
    ..close();
  c.drawPath(
    p,
    Paint()
      ..shader = _lin(r, const [Color(0xFFFFE680), Color(0xFFE59A1F)], false),
  );
  c.drawCircle(
    Offset(r.center.dx, r.top + h * 0.82),
    w * 0.09,
    _fill(const Color(0xFFB8741A)),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(r.left + w * 0.3, r.top + h * 0.2, w * 0.06, h * 0.35),
      Radius.circular(w),
    ),
    _fill(Colors.white.withValues(alpha: 0.45)),
  );
}

/// [t] = vueltas de la aguja larga (1 = 60 min).
void paintClock(Canvas c, Rect r, double t) {
  final cc = r.center;
  final rad = r.shortestSide * 0.46;
  c.drawCircle(cc, rad * 1.06, _fill(const Color(0xFFFFCB57)));
  c.drawCircle(cc, rad, _fill(_cream));
  final tick = Paint()
    ..strokeWidth = rad * 0.05
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF172750);
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    final d = Offset(math.cos(a), math.sin(a));
    c.drawLine(cc + d * rad * 0.82, cc + d * rad * 0.94, tick);
  }
  final ma = t * 2 * math.pi - math.pi / 2;
  final ha = t * 2 * math.pi / 12 - math.pi / 2;
  c.drawLine(
    cc,
    cc + Offset(math.cos(ha), math.sin(ha)) * rad * 0.5,
    Paint()
      ..strokeWidth = rad * 0.1
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF172750),
  );
  c.drawLine(
    cc,
    cc + Offset(math.cos(ma), math.sin(ma)) * rad * 0.75,
    Paint()
      ..strokeWidth = rad * 0.06
      ..strokeCap = StrokeCap.round
      ..color = _red,
  );
  c.drawCircle(cc, rad * 0.07, _fill(const Color(0xFF172750)));
}

void paintSantaHat(Canvas c, Rect r, double t) {
  final w = r.width, h = r.height;
  final p = Path()
    ..moveTo(r.left + w * 0.1, r.bottom - h * 0.25)
    ..quadraticBezierTo(
      r.left + w * 0.15,
      r.top + h * 0.05,
      r.center.dx + w * 0.2,
      r.top + h * 0.2,
    )
    ..quadraticBezierTo(
      r.right - w * 0.05,
      r.top + h * 0.35,
      r.right - w * 0.2,
      r.top + h * 0.7,
    )
    ..lineTo(r.right - w * 0.1, r.bottom - h * 0.25)
    ..close();
  c.drawPath(
    p,
    Paint()
      ..shader = _lin(r, const [Color(0xFFFF6B80), Color(0xFFC72643)], false),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(r.left, r.bottom - h * 0.33, w, h * 0.2),
      Radius.circular(h * 0.1),
    ),
    _fill(Colors.white),
  );
  c.drawCircle(
    Offset(r.center.dx + w * 0.22, r.top + h * 0.22),
    w * 0.1,
    _fill(Colors.white),
  );
}

typedef ArtFn = void Function(Canvas, Rect, double);

final Map<Art, ArtFn> _painters = {
  Art.giftBox: paintGiftBox,
  Art.tree: paintTree,
  Art.ornament: paintOrnament,
  Art.candyCane: paintCandyCane,
  Art.star: paintStar,
  Art.nutella: paintNutella,
  Art.mic: paintMic,
  Art.gamepad: paintGamepad,
  Art.soap: paintSoap,
  Art.shower: paintShower,
  Art.basket: paintBasket,
  Art.trophy: paintTrophy,
  Art.tv: paintTv,
  Art.heart: paintHeart,
  Art.fingerprint: paintFingerprint,
  Art.shield: paintShield,
  Art.lock: paintLock,
  Art.phone: paintPhone,
  Art.bell: paintBell,
  Art.clock: paintClock,
  Art.santaHat: paintSantaHat,
};

void paintArt(Art art, Canvas canvas, Rect rect, [double t = 0]) =>
    _painters[art]!(canvas, rect, t);

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.art, this.t);
  final Art art;
  final double t;

  @override
  void paint(Canvas canvas, Size size) =>
      paintArt(art, canvas, Offset.zero & size, t);

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art || old.t != t;
}

/// Widget que muestra una ilustración.
class ArtIcon extends StatelessWidget {
  const ArtIcon(this.art, {super.key, this.size = 80, this.t = 0});
  final Art art;
  final double size;
  final double t;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(size: Size.square(size), painter: _ArtPainter(art, t)),
  );
}

/// Sprites pre-renderizados para el minijuego (mejor rendimiento).
class Sprites {
  Sprites._();
  static final Map<Art, ui.Image> _cache = {};

  static Future<void> preload(Iterable<Art> arts, {int px = 192}) async {
    for (final a in arts) {
      if (_cache.containsKey(a)) continue;
      try {
        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec);
        paintArt(a, canvas, Rect.fromLTWH(0, 0, px.toDouble(), px.toDouble()));
        _cache[a] = await rec.endRecording().toImage(px, px);
      } catch (_) {}
    }
  }

  static ui.Image? of(Art a) => _cache[a];
}
