import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/constants/app_config.dart';
import '../../../core/theme/app_colors.dart';

/// Latido continuo (escala) para cualquier hijo.
class PulseScale extends StatefulWidget {
  const PulseScale({
    super.key,
    required this.child,
    this.amount = 0.12,
    this.ms = 800,
  });
  final Widget child;
  final double amount;
  final int ms;

  @override
  State<PulseScale> createState() => _PulseScaleState();
}

class _PulseScaleState extends State<PulseScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.ms),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, child) => Transform.scale(
      scale: 1 + widget.amount * Curves.easeInOut.transform(_c.value),
      child: child,
    ),
    child: widget.child,
  );
}

/// Reloj de misión: cuenta hacia delante en segundos, se pausa si la app
/// está en segundo plano y admite «adelantar» desde el modo debug.
class MissionClock {
  MissionClock({required TickerProvider vsync, required this.onTick}) {
    _ticker = vsync.createTicker(_tick);
  }

  final void Function(double seconds) onTick;
  late final Ticker _ticker;
  double seconds = 0;
  Duration _last = Duration.zero;

  void start() {
    seconds = 0;
    _last = Duration.zero;
    if (!_ticker.isActive) _ticker.start();
  }

  void stop() {
    if (_ticker.isActive) _ticker.stop();
  }

  void skip(double s) {
    seconds += s;
    onTick(seconds);
  }

  void _tick(Duration e) {
    final dt = ((e - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = e;
    if (AppPause.paused) return;
    seconds += dt * DevConfig.animSpeed;
    onTick(seconds);
  }

  void dispose() => _ticker.dispose();
}

/// Tijeras dibujadas (solo se usan después de revelar la última misión).
class ScissorsPainter extends CustomPainter {
  const ScissorsPainter({this.color = AppColors.gold, this.open = 0.3});
  final Color color;
  final double open;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.55);
    final blade = Paint()..color = const Color(0xFFDCE6F5);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.07
      ..color = color;
    for (final s in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(s * open);
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(-s * size.width * 0.06, -size.height * 0.55)
        ..lineTo(s * size.width * 0.04, -size.height * 0.5)
        ..close();
      canvas.drawPath(path, blade);
      canvas.drawCircle(
        Offset(s * size.width * 0.14, size.height * 0.3),
        size.width * 0.13,
        ring,
      );
      canvas.restore();
    }
    canvas.drawCircle(c, size.width * 0.04, Paint()..color = color);
  }

  @override
  bool shouldRepaint(ScissorsPainter old) => old.open != open;
}

/// Peine dibujado (solo tras la revelación).
class CombPainter extends CustomPainter {
  const CombPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.35),
      Radius.circular(size.height * 0.1),
    );
    canvas.drawRRect(body, Paint()..color = AppColors.pink);
    const n = 9;
    for (var i = 0; i < n; i++) {
      final x = size.width * (0.04 + 0.92 * i / (n - 1));
      canvas.drawLine(
        Offset(x, size.height * 0.3),
        Offset(x, size.height * (0.9 - 0.02 * (i % 2))),
        Paint()
          ..strokeWidth = size.width * 0.03
          ..strokeCap = StrokeCap.round
          ..color = AppColors.pink,
      );
    }
  }

  @override
  bool shouldRepaint(CombPainter old) => false;
}

/// Pequeña cuenta de segundos grande y legible desde lejos.
class BigNumber extends StatelessWidget {
  const BigNumber(this.value, {super.key, this.size = 220, this.color});
  final int value;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(value),
    tween: Tween(begin: 1.35, end: 1),
    duration: const Duration(milliseconds: 350),
    curve: Curves.easeOutBack,
    builder: (_, v, child) => Transform.scale(scale: v, child: child),
    child: Text(
      '$value',
      style: TextStyle(
        fontFamily: 'Fredoka',
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1,
        color: color ?? AppColors.warmWhite,
        decoration: TextDecoration.none,
        shadows: [
          Shadow(
            color: AppColors.gold.withValues(alpha: 0.6),
            blurRadius: 24 + 6 * math.sin(value.toDouble()),
          ),
        ],
      ),
    ),
  );
}
