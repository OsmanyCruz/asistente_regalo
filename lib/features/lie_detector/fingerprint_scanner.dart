import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/art/art.dart';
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
  bool _lifted = false;
  int? _pointer;
  int _msg = -1;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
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

  void _down(PointerDownEvent e) {
    if (!_introDone || _complete) return;
    _pointer = e.pointer;
    holding = true;
    _lifted = false;
    if (_msg < 0) _msg = 0;
    AudioService.instance.startLoop(Sfx.scanner, volume: 0.7);
    setState(() {});
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (_complete) return;
    holding = false;
    _lifted = progress > 0;
    AudioService.instance.stopLoop();
    if (_lifted) AudioService.instance.sfx(Sfx.incorrect, volume: 0.5);
    setState(() {});
  }

  Widget _left(BuildContext context) {
    if (!_introDone) {
      return Narrator(
        key: const ValueKey('scan-intro'),
        lines: S.scannerIntro,
        size: 36,
        onDone: () => setState(() => _introDone = true),
      );
    }
    final String text;
    Color color = AppColors.ice;
    if (_complete) {
      text = S.scanMessages[5];
      color = AppColors.green;
    } else if (!holding && _lifted) {
      text = S.scanLifted;
      color = AppColors.gold;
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
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: _down,
                        onPointerUp: _up,
                        onPointerCancel: _up,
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
    // huella: tenue + iluminada por progreso (de abajo hacia arriba)
    final fp = Rect.fromCenter(center: c, width: R * 0.95, height: R * 0.95);
    canvas.saveLayer(
      fp.inflate(8),
      Paint()
        ..colorFilter = ColorFilter.mode(
          base.withValues(alpha: 0.25),
          BlendMode.srcIn,
        ),
    );
    paintFingerprint(canvas, fp, 0);
    canvas.restore();
    final litTop = fp.bottom - fp.height * s.progress;
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(fp.left - 8, litTop, fp.right + 8, fp.bottom + 8),
    );
    canvas.saveLayer(
      fp.inflate(8),
      Paint()
        ..colorFilter = ColorFilter.mode(
          s._complete ? AppColors.green : Colors.white,
          BlendMode.srcIn,
        ),
    );
    paintFingerprint(canvas, fp, 0);
    canvas.restore();
    canvas.restore();
    // línea de escaneo
    if (active) {
      final y = fp.top + (math.sin(t * 5) * 0.5 + 0.5) * fp.height;
      canvas.drawRect(
        Rect.fromLTRB(fp.left - R * 0.1, y - 3, fp.right + R * 0.1, y + 3),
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
