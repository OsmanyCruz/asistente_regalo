import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_config.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/responsive.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/widgets/animated_dialogue.dart';
import '../../core/widgets/scene_background.dart';
import '../adventure/adventure_controller.dart';

class FingerprintScannerScreen extends StatefulWidget {
  const FingerprintScannerScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<FingerprintScannerScreen> createState() =>
      _FingerprintScannerScreenState();
}

class _FingerprintScannerScreenState extends State<FingerprintScannerScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _time = ValueNotifier(0);
  Duration _last = Duration.zero;
  double progress = 0;
  bool holding = false;
  bool _introDone = false;
  bool _complete = false;
  Timer? _startTimer;
  int _msg = -1;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _ticker.dispose();
    _time.dispose();
    AudioService.instance.stopLoop();
    super.dispose();
  }

  void _tick(Duration e) {
    final dt = ((e - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = e;
    if (AppPause.paused) return;
    _time.value += dt;
    if (holding && !_complete) {
      progress =
          (progress + dt / (AppConfig.scannerSeconds / DevConfig.animSpeed))
              .clamp(0.0, 1.0);
      final m = math.min(5, (progress * 6).floor());
      if (progress >= 1) {
        _finish();
      } else if (m != _msg) {
        _msg = m;
        setState(() {});
      }
    }
  }

  void _finish() {
    _complete = true;
    holding = false;
    _msg = 5;
    AudioService.instance.stopLoop();
    AudioService.instance.sfx(Sfx.correct);
    AudioService.instance.sfx(Sfx.magic, volume: 0.7);
    setState(() {});
  }

  /// Escaneo facial simulado (sin cámara): arranca solo tras la introducción.
  void _startScan() {
    if (!mounted || _complete) return;
    holding = true;
    _msg = 0;
    AudioService.instance.startLoop(Sfx.scanner, volume: 0.7);
    setState(() {});
  }

  Widget _left(BuildContext context) {
    if (!_introDone) {
      return Narrator(
        key: const ValueKey('scan-intro'),
        lines: S.scannerIntro,
        size: 36,
        onDone: () {
          setState(() => _introDone = true);
          _startTimer = Timer(const Duration(milliseconds: 1400), _startScan);
        },
      );
    }
    final String text;
    Color color = AppColors.ice;
    if (_complete) {
      text = S.scanMessages[5];
      color = AppColors.green;
    } else if (_msg < 0) {
      text = S.scanHold;
    } else {
      text = S.scanMessages[_msg];
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GlassPanel(
          child: SizedBox(
            height: context.s(110),
            width: double.infinity,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (c, a) => ScaleTransition(
                  scale: a,
                  child: FadeTransition(opacity: a, child: c),
                ),
                child: FittedBox(
                  key: ValueKey(text),
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: AppText.title(context.s(36), color: color),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: context.s(22)),
        ClipRRect(
          borderRadius: BorderRadius.circular(context.s(14)),
          child: Container(
            height: context.s(30),
            color: Colors.black.withValues(alpha: 0.4),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: progress.clamp(0.02, 1),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.ice, AppColors.green],
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: context.s(10)),
        Text(
          '${(progress * 100).round()} %',
          style: AppText.title(context.s(26), color: AppColors.ice),
        ),
        SizedBox(height: context.s(22)),
        SizedBox(
          height: context.s(100),
          child: _complete
              ? DelayedReveal(
                  delay: const Duration(milliseconds: 900),
                  child: BounceButton(
                    label: S.start,
                    color: AppColors.green,
                    fontSize: 34,
                    minWidth: 300,
                    onTap: () => widget.controller.advance(
                      AdventureStage.fingerprintScanner,
                    ),
                  ),
                )
              : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SceneBackground(
      style: BgStyle.scanner,
      snow: false,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(context.s(30)),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: ValueListenableBuilder<double>(
                  valueListenable: _time,
                  builder: (context, _, _) => _left(context),
                ),
              ),
              SizedBox(width: context.s(24)),
              Expanded(
                flex: 5,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final side = math.min(box.maxWidth, box.maxHeight);
                    return Center(
                      child: Listener(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            size: Size.square(side),
                            painter: _ScannerPainter(this, _time),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerPainter extends CustomPainter {
  _ScannerPainter(this.s, this.time) : super(repaint: time);
  final _FingerprintScannerScreenState s;
  final ValueNotifier<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final R = size.shortestSide / 2;
    final t = time.value;
    final active = s.holding;
    final base = s._complete ? AppColors.green : AppColors.ice;

    // anillos concéntricos
    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(
        c,
        R * (0.45 + i * 0.13),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = base.withValues(alpha: 0.16 + (active ? 0.1 : 0)),
      );
    }
    // ondas expansivas
    if (active || s._complete) {
      for (var i = 0; i < 3; i++) {
        final p = ((t * 0.7) + i / 3) % 1.0;
        canvas.drawCircle(
          c,
          R * (0.45 + p * 0.55),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4 * (1 - p)
            ..color = base.withValues(alpha: (1 - p) * 0.7),
        );
      }
    }
    // disco
    final disc = Rect.fromCircle(center: c, radius: R * 0.62);
    canvas.drawCircle(
      c,
      R * 0.62,
      Paint()
        ..shader = RadialGradient(
          colors: [base.withValues(alpha: 0.28), const Color(0xFF071533)],
        ).createShader(disc),
    );
    canvas.drawCircle(
      c,
      R * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = base,
    );
    // arco de progreso
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: R * 0.7),
      -math.pi / 2,
      2 * math.pi * s.progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 10
        ..color = AppColors.gold,
    );
    // rostro: tenue + iluminado por el progreso (de abajo hacia arriba)
    final fp = Rect.fromCenter(center: c, width: R * 0.95, height: R * 0.95);
    void face(Color col, double alpha) {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = R * 0.022
        ..color = col.withValues(alpha: alpha);
      final w = R * 0.34;
      final h = R * 0.44;
      // óvalo de la cara
      canvas.drawOval(
        Rect.fromCenter(
          center: c.translate(0, R * 0.02),
          width: w * 2,
          height: h * 2,
        ),
        p,
      );
      // ojos
      for (final sx in [-1.0, 1.0]) {
        final e = c.translate(sx * R * 0.15, -R * 0.1);
        canvas.drawOval(
          Rect.fromCenter(center: e, width: R * 0.15, height: R * 0.075),
          p,
        );
        canvas.drawCircle(e, R * 0.018, p..style = PaintingStyle.fill);
        p.style = PaintingStyle.stroke;
        // cejas
        canvas.drawArc(
          Rect.fromCenter(
            center: e.translate(0, -R * 0.06),
            width: R * 0.2,
            height: R * 0.1,
          ),
          math.pi * 1.1,
          math.pi * 0.8,
          false,
          p,
        );
      }
      // nariz
      final nose = Path()
        ..moveTo(c.dx, c.dy - R * 0.06)
        ..lineTo(c.dx - R * 0.045, c.dy + R * 0.1)
        ..lineTo(c.dx + R * 0.045, c.dy + R * 0.1);
      canvas.drawPath(nose, p);
      // boca
      canvas.drawArc(
        Rect.fromCenter(
          center: c.translate(0, R * 0.2),
          width: R * 0.26,
          height: R * 0.14,
        ),
        math.pi * 0.1,
        math.pi * 0.8,
        false,
        p,
      );
    }

    canvas.saveLayer(fp.inflate(R * 0.2), Paint());
    face(base, 0.3);
    canvas.restore();
    final litTop = fp.bottom - fp.height * s.progress;
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(
        fp.left - R * 0.2,
        litTop,
        fp.right + R * 0.2,
        fp.bottom + R * 0.2,
      ),
    );
    face(s._complete ? AppColors.green : Colors.white, 1);
    // puntos de malla facial
    final dot = Paint()..color = AppColors.gold;
    for (final o in const [
      Offset(-0.15, -0.1),
      Offset(0.15, -0.1),
      Offset(0, 0.05),
      Offset(-0.1, 0.2),
      Offset(0.1, 0.2),
      Offset(-0.25, 0.05),
      Offset(0.25, 0.05),
      Offset(0, -0.3),
      Offset(0, 0.36),
      Offset(-0.2, 0.28),
      Offset(0.2, 0.28),
      Offset(-0.22, -0.22),
      Offset(0.22, -0.22),
    ]) {
      canvas.drawCircle(c + o * R, R * 0.016, dot);
    }
    canvas.restore();
    // esquinas del visor
    final br = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = R * 0.03
      ..color = AppColors.gold.withValues(alpha: 0.9);
    final v = Rect.fromCenter(center: c, width: R * 1.5, height: R * 1.5);
    final l = R * 0.16;
    for (final sx in [-1.0, 1.0]) {
      for (final sy in [-1.0, 1.0]) {
        final k = Offset(sx < 0 ? v.left : v.right, sy < 0 ? v.top : v.bottom);
        canvas.drawPath(
          Path()
            ..moveTo(k.dx - sx * l, k.dy)
            ..lineTo(k.dx, k.dy)
            ..lineTo(k.dx, k.dy - sy * l),
          br,
        );
      }
    }
    // línea de escaneo
    if (active) {
      final vr = Rect.fromCenter(center: c, width: R * 1.5, height: R * 1.5);
      final y = vr.top + (math.sin(t * 3) * 0.5 + 0.5) * vr.height;
      canvas.drawRect(
        Rect.fromLTRB(vr.left, y - 3, vr.right, y + 3),
        Paint()
          ..color = AppColors.ice
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    // pulso suave si espera el dedo
    if (!active && !s._complete && s._introDone) {
      final p = (math.sin(t * 3) + 1) / 2;
      canvas.drawCircle(
        c,
        R * (0.64 + 0.06 * p),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColors.gold.withValues(alpha: 0.7 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_ScannerPainter old) => false;
}
