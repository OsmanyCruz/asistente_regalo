import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/art/art.dart';
import '../../core/constants/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/responsive.dart';

/// Micrófono grande que reacciona al volumen (0..1): anillos, ondas,
/// ecualizador, partículas y un medidor sencillo. Sin datos técnicos.
class MicView extends StatefulWidget {
  const MicView({
    super.key,
    required this.level,
    this.progress,
    this.active = false,
    this.success = false,
  });

  /// Intensidad 0..1.
  final ValueListenable<double> level;

  /// Barra que se va llenando (0..1). Si es nula, muestra el volumen en vivo.
  final ValueListenable<double>? progress;
  final bool active;
  final bool success;

  @override
  State<MicView> createState() => _MicViewState();
}

class _MicViewState extends State<MicView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _t = ValueNotifier(0);
  double _disp = 0;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) {
      final dt = ((e - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
      _last = e;
      if (AppPause.paused) return;
      final target = widget.active ? widget.level.value : 0.0;
      _disp += (target - _disp) * (1 - math.exp(-dt * 12));
      _t.value += dt;
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.success ? AppColors.green : AppColors.ice;
    return LayoutBuilder(
      builder: (context, box) {
        final side = math.min(box.maxWidth, box.maxHeight - context.s(56));
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: side,
              height: side,
              child: AnimatedBuilder(
                animation: _t,
                builder: (_, _) {
                  final pulse = widget.active
                      ? 1 + 0.16 * _disp
                      : 1 + 0.04 * math.sin(_t.value * 3);
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: Size.square(side),
                        painter: _MicPainter(
                          _disp,
                          _t.value,
                          color,
                          widget.active,
                        ),
                      ),
                      Transform.scale(
                        scale: pulse,
                        child: ArtIcon(Art.mic, size: side * 0.46),
                      ),
                    ],
                  );
                },
              ),
            ),
            SizedBox(height: context.s(10)),
            _Meter(
              level: _t,
              get: () => widget.progress?.value ?? _disp,
              live: () => _disp,
              color: color,
            ),
          ],
        );
      },
    );
  }
}

class _Meter extends StatelessWidget {
  const _Meter({
    required this.level,
    required this.get,
    required this.live,
    required this.color,
  });
  final double Function() live;
  final ValueNotifier<double> level;
  final double Function() get;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: level,
    builder: (_, _) {
      final v = get().clamp(0.0, 1.0);
      return Container(
        height: context.s(34),
        width: math.min(context.s(420), MediaQuery.sizeOf(context).width * 0.8),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: color.withValues(alpha: 0.7), width: 2),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: math.max(0.04, v),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.2 + 0.7 * live()),
                    blurRadius: 4 + 18 * live(),
                  ),
                ],
                gradient: LinearGradient(
                  colors: [AppColors.green, AppColors.gold, AppColors.pink],
                  stops: const [0, 0.6, 1],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _MicPainter extends CustomPainter {
  _MicPainter(this.level, this.t, this.color, this.active);
  final double level;
  final double t;
  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final R = size.shortestSide / 2;
    // anillos que crecen con el volumen
    for (var i = 0; i < 4; i++) {
      final base = 0.48 + i * 0.12;
      final r = R * (base + level * 0.1 * (i + 1) / 2);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = color.withValues(alpha: 0.12 + 0.35 * level / (i + 1)),
      );
    }
    // ondas expansivas
    if (active) {
      for (var i = 0; i < 3; i++) {
        final p = ((t * (0.5 + level)) + i / 3) % 1.0;
        canvas.drawCircle(
          c,
          R * (0.4 + p * 0.6),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4 * (1 - p)
            ..color = color.withValues(alpha: (1 - p) * (0.25 + level * 0.6)),
        );
      }
    }
    // ecualizador circular
    const bars = 28;
    for (var i = 0; i < bars; i++) {
      final a = i * 2 * math.pi / bars;
      final wob = 0.5 + 0.5 * math.sin(t * 7 + i * 1.7);
      final len = R * (0.05 + (active ? level * 0.24 * wob : 0.02 * wob));
      final from = c + Offset(math.cos(a), math.sin(a)) * R * 0.52;
      final to = c + Offset(math.cos(a), math.sin(a)) * (R * 0.52 + len);
      canvas.drawLine(
        from,
        to,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = R * 0.028
          ..color = Color.lerp(color, AppColors.pink, wob * level)!,
      );
    }
    // partículas que reaccionan al sonido
    if (active) {
      for (var i = 0; i < 20; i++) {
        final f = (t * (0.3 + level) + i * 0.173) % 1.0;
        final a = i * 2.399 + t * 0.4;
        final rr = R * (0.55 + 0.45 * f);
        canvas.drawCircle(
          c + Offset(math.cos(a), math.sin(a)) * rr,
          1.5 + (i % 3) * (1 + level),
          Paint()
            ..color = AppColors.gold.withValues(alpha: (1 - f) * (0.3 + level)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MicPainter old) => true;
}
