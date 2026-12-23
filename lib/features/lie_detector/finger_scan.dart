import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/art/art.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_config.dart';
import '../../core/constants/app_strings.dart';
import '../../core/platform/desktop.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/responsive.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/widgets/animated_dialogue.dart';
import '../../core/widgets/effects.dart';
import '../debug/dev_hooks.dart';

/// Mensajes por tramo de progreso: (límite superior exclusivo, texto).
typedef ScanMessages = List<(double, String)>;

/// Escáner de huella ficticio y reutilizable (Agustina y mamá).
/// Solo avanza mientras haya un dedo apoyado; no usa biometría real.
/// En computador es un «escáner de mirada» (también ficticio, sin cámara):
/// se pulsa un botón y avanza mientras se mira un ojo que sigue al ratón.
class FingerScanner extends StatefulWidget {
  const FingerScanner({
    super.key,
    required this.title,
    required this.instruction,
    required this.messages,
    required this.doneText,
    required this.lifted,
    required this.onComplete,
    this.onFinish,
    this.color = AppColors.ice,
    this.patience = false,
    this.celebration = const [Art.star],
    this.seconds,
  });

  final String title;
  final String instruction;
  final ScanMessages messages;
  final String doneText;
  final List<String> lifted;
  final VoidCallback onComplete;

  /// Se llama en cuanto el escaneo llega al 100 % (antes de la celebración).
  final VoidCallback? onFinish;

  /// Color base de la huella (celeste para Agustina, rosa para mamá).
  final Color color;

  /// Muestra la barra extra de «nivel de paciencia» que se desborda.
  final bool patience;

  /// Ilustraciones que flotan al confirmar.
  final List<Art> celebration;
  final double? seconds;

  @override
  State<FingerScanner> createState() => FingerScannerState();
}

class FingerScannerState extends State<FingerScanner>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _time = ValueNotifier(0);
  final Set<int> _pointers = {};
  Duration _last = Duration.zero;
  Timer? _doneTimer;
  double progress = 0;
  bool _complete = false;
  bool _patienceSfx = false;
  int _hapticStep = 0;

  /// En computador: la persona ya dijo que está mirando.
  bool _looking = false;

  /// Hacia dónde mira el ojo (-1…1), según el ratón.
  Offset gaze = Offset.zero;

  bool get holding => (_looking || _pointers.isNotEmpty) && !_complete;
  bool get completed => _complete;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    if (kDebugMode) DevHooks.completeScan.addListener(_debugComplete);
  }

  @override
  void dispose() {
    if (kDebugMode) DevHooks.completeScan.removeListener(_debugComplete);
    _doneTimer?.cancel();
    _ticker.dispose();
    _time.dispose();
    AudioService.instance.stopLoop();
    super.dispose();
  }

  void _debugComplete() {
    if (!_complete) {
      progress = 1;
      _finish();
    }
  }

  void _tick(Duration e) {
    final dt = ((e - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = e;
    if (AppPause.paused) {
      if (_pointers.isNotEmpty || _looking) {
        _pointers.clear();
        _looking = false;
        AudioService.instance.stopLoop();
      }
      return;
    }
    _time.value += dt;
    if (holding) {
      final secs = widget.seconds ?? AppConfig.scannerSeconds.toDouble();
      progress = (progress + dt / (secs / DevConfig.animSpeed)).clamp(0.0, 1.0);
      final step = (progress * 10).floor();
      if (step != _hapticStep) {
        _hapticStep = step;
        HapticFeedback.selectionClick();
      }
      if (widget.patience && !_patienceSfx && progress >= 0.6) {
        _patienceSfx = true;
        AudioService.instance.sfx(Sfx.star, volume: 0.7);
        AudioService.instance.sfx(Sfx.bounce, volume: 0.6);
      }
      if (progress >= 1) {
        _finish();
      } else {
        setState(() {});
      }
    }
  }

  void _finish() {
    _complete = true;
    _pointers.clear();
    _looking = false;
    AudioService.instance.stopLoop();
    AudioService.instance.sfx(Sfx.correct);
    AudioService.instance.sfx(Sfx.magic, volume: 0.7);
    HapticFeedback.mediumImpact();
    widget.onFinish?.call();
    setState(() {});
    _doneTimer = Timer(DevConfig.dur(2200), () {
      if (mounted) widget.onComplete();
    });
  }

  void _look() {
    if (_complete || _looking) return;
    _looking = true;
    AudioService.instance.startLoop(Sfx.scanner, volume: 0.7);
    setState(() {});
  }

  void _down(PointerDownEvent e) {
    if (isDesktop) return _look();
    if (_complete) return;
    final first = _pointers.isEmpty;
    _pointers.add(e.pointer);
    if (first) {
      AudioService.instance.startLoop(Sfx.scanner, volume: 0.7);
    }
    setState(() {});
  }

  void _up(PointerEvent e) {
    if (!_pointers.remove(e.pointer)) return;
    if (_pointers.isEmpty && !_complete) {
      AudioService.instance.stopLoop();
      if (progress > 0) AudioService.instance.sfx(Sfx.incorrect, volume: 0.5);
    }
    setState(() {});
  }

  String get _message {
    if (_complete) return widget.doneText;
    if (!holding && progress > 0) {
      return isDesktop
          ? 'Sigue mirando: pulsa el botón otra vez. 👀'
          : widget.lifted.join('\n');
    }
    if (progress <= 0 && !holding) return forDevice(widget.instruction);
    for (final (limit, text) in widget.messages) {
      if (progress < limit) return forDevice(text);
    }
    return forDevice(widget.messages.last.$2);
  }

  Color get _accent => _complete ? AppColors.green : widget.color;

  Widget _left(BuildContext context) {
    final text = _message;
    final color = _complete
        ? AppColors.green
        : (!holding && progress > 0)
        ? AppColors.gold
        : AppColors.warmWhite;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            widget.title,
            textAlign: TextAlign.center,
            style: AppText.title(context.s(30), color: AppColors.gold),
          ),
        ),
        SizedBox(height: context.s(16)),
        GlassPanel(
          child: SizedBox(
            height: context.s(130),
            width: double.infinity,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (c, a) => ScaleTransition(
                  scale: a,
                  child: FadeTransition(opacity: a, child: c),
                ),
                child: LayoutBuilder(
                  key: ValueKey(text),
                  builder: (context, box) => FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: box.maxWidth),
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: AppText.title(context.s(32), color: color),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: context.s(18)),
        ClipRRect(
          borderRadius: BorderRadius.circular(context.s(14)),
          child: Container(
            height: context.s(26),
            color: Colors.black.withValues(alpha: 0.4),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: progress.clamp(0.02, 1),
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_accent, AppColors.green]),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: context.s(6)),
        Text(
          '${(progress * 100).round()} %',
          style: AppText.title(context.s(24), color: _accent),
        ),
        if (widget.patience) ...[
          SizedBox(height: context.s(10)),
          AnimatedOpacity(
            opacity: progress >= 0.4 || _complete ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            child: _PatienceBar(progress: progress, time: _time),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AdaptiveSplit(
          flex: const [5, 5],
          portraitFlex: const [4, 6],
          gap: context.s(24),
          first: ValueListenableBuilder<double>(
            valueListenable: _time,
            builder: (context, _, _) => _left(context),
          ),
          second: LayoutBuilder(
            builder: (context, box) {
              final buttonHeight = isDesktop ? context.s(110) : 0.0;
              final side = math.min(box.maxWidth, box.maxHeight - buttonHeight);
              final scanner = Center(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _down,
                  onPointerUp: _up,
                  onPointerCancel: _up,
                  child: SizedBox(
                    width: side,
                    height: side,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        RepaintBoundary(
                          child: CustomPaint(
                            size: Size.square(side),
                            painter: _ScanPainter(this, _time),
                          ),
                        ),
                        if (_complete)
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 700),
                            curve: Curves.elasticOut,
                            builder: (_, v, child) =>
                                Transform.scale(scale: v, child: child),
                            child: Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.green,
                              size: side * 0.42,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
              if (!isDesktop) return scanner;
              return MouseRegion(
                onHover: (e) {
                  gaze = Offset(
                    (e.localPosition.dx / box.maxWidth * 2 - 1).clamp(-1, 1),
                    (e.localPosition.dy / box.maxHeight * 2 - 1).clamp(-1, 1),
                  );
                },
                child: Column(
                  children: [
                    Expanded(child: scanner),
                    SizedBox(
                      height: buttonHeight,
                      child: _looking || _complete
                          ? null
                          : Center(
                              child: BounceButton(
                                label: '👀 ¡ESTOY MIRANDO!',
                                color: AppColors.green,
                                fontSize: 28,
                                minWidth: 320,
                                onTap: _look,
                              ),
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        if (_complete)
          IgnorePointer(
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (final a in widget.celebration)
                  FloatingArt(art: a, count: 12),
              ],
            ),
          ),
      ],
    );
  }
}

class _ScanPainter extends CustomPainter {
  _ScanPainter(this.s, this.time) : super(repaint: time);
  final FingerScannerState s;
  final ValueNotifier<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final R = size.shortestSide / 2;
    final t = time.value;
    final active = s.holding;
    final done = s._complete;
    final base = done ? AppColors.green : s.widget.color;

    // anillos concéntricos
    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(
        c,
        R * (0.45 + i * 0.13),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = base.withValues(alpha: 0.16 + (active ? 0.12 : 0)),
      );
    }
    // ondas expansivas
    if (active || done) {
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
          colors: [
            base.withValues(alpha: active ? 0.42 : 0.28),
            const Color(0xFF071533),
          ],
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
    if (!done && isDesktop) _paintEye(canvas, c, R, base, active, t);
    // huella: tenue + iluminada por progreso (de abajo hacia arriba)
    if (!done && !isDesktop) {
      final fp = Rect.fromCenter(center: c, width: R * 0.95, height: R * 0.95);
      canvas.saveLayer(
        fp.inflate(8),
        Paint()
          ..colorFilter = ColorFilter.mode(
            base.withValues(alpha: 0.3),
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
          ..colorFilter = const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      );
      paintFingerprint(canvas, fp, 0);
      canvas.restore();
      canvas.restore();
      // línea de escaneo vertical
      if (active) {
        final y = fp.top + (math.sin(t * 5) * 0.5 + 0.5) * fp.height;
        canvas.drawRect(
          Rect.fromLTRB(fp.left - R * 0.1, y - 3, fp.right + R * 0.1, y + 3),
          Paint()
            ..color = base
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
    }
    // partículas tecnológicas
    if (active || done) {
      for (var i = 0; i < 24; i++) {
        final f = (t * 0.5 + i * 0.137) % 1.0;
        final a = i * 2 * math.pi / 24 + t * (i.isEven ? 0.6 : -0.6);
        final rr = R * (0.62 + 0.38 * f);
        canvas.drawCircle(
          c + Offset(math.cos(a), math.sin(a)) * rr,
          1.5 + (i % 3),
          Paint()..color = base.withValues(alpha: (1 - f) * 0.9),
        );
      }
    }
    // pulso suave si espera el dedo
    if (!active && !done) {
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

  /// Ojo que sigue al ratón: el iris se «llena» con el progreso.
  void _paintEye(
    Canvas canvas,
    Offset c,
    double R,
    Color base,
    bool active,
    double t,
  ) {
    final w = R * 0.5, h = R * 0.3;
    final eye = Path()
      ..moveTo(c.dx - w, c.dy)
      ..quadraticBezierTo(c.dx, c.dy - h * 2, c.dx + w, c.dy)
      ..quadraticBezierTo(c.dx, c.dy + h * 2, c.dx - w, c.dy)
      ..close();
    canvas.drawPath(eye, Paint()..color = Colors.white);
    canvas.save();
    canvas.clipPath(eye);
    final ic = c + Offset(s.gaze.dx * w * 0.3, s.gaze.dy * h * 0.25);
    final ir = h * 0.82;
    canvas.drawCircle(ic, ir, Paint()..color = const Color(0xFF172750));
    canvas.drawCircle(
      ic,
      ir * (0.35 + 0.65 * s.progress),
      Paint()..color = base,
    );
    canvas.drawCircle(ic, ir * 0.38, Paint()..color = const Color(0xFF071533));
    canvas.drawCircle(
      ic + Offset(ir * 0.28, -ir * 0.3),
      ir * 0.16,
      Paint()..color = Colors.white,
    );
    if (active) {
      final x = c.dx + math.sin(t * 4) * w;
      canvas.drawRect(
        Rect.fromLTRB(x - 3, c.dy - h * 1.2, x + 3, c.dy + h * 1.2),
        Paint()
          ..color = base
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.restore();
    canvas.drawPath(
      eye,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = base,
    );
  }

  @override
  bool shouldRepaint(_ScanPainter old) => false;
}

/// Barra de «nivel de paciencia»: se llena muy rápido y rebasa el límite
/// con una sobrecarga controlada (dibujada, sin desbordar el layout).
class _PatienceBar extends StatelessWidget {
  const _PatienceBar({required this.progress, required this.time});
  final double progress;
  final ValueNotifier<double> time;

  @override
  Widget build(BuildContext context) {
    final seg = ((progress - 0.4) / 0.6).clamp(0.0, 1.0);
    final fill = (seg * 3).clamp(0.0, 1.0);
    final over = ((seg - 0.33) / 0.67).clamp(0.0, 1.0);
    final text = over > 0
        ? '${100 + (over * 899).round()} %'
        : '${(fill * 100).round()} %';
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  S.patience,
                  style: AppText.body(context.s(20), weight: 800),
                ),
              ),
            ),
            Text(
              text,
              style: AppText.title(
                context.s(22),
                color: over > 0 ? AppColors.gold : AppColors.pink,
              ),
            ),
          ],
        ),
        SizedBox(height: context.s(4)),
        SizedBox(
          height: context.s(34),
          width: double.infinity,
          child: ValueListenableBuilder<double>(
            valueListenable: time,
            builder: (_, t, _) =>
                CustomPaint(painter: _PatiencePainter(fill, over, t)),
          ),
        ),
      ],
    );
  }
}

class _PatiencePainter extends CustomPainter {
  _PatiencePainter(this.fill, this.over, this.t);
  final double fill;
  final double over;
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    final trackW = s.width * 0.82;
    final h = s.height * 0.5;
    final cy = s.height / 2;
    final track = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, cy - h / 2, trackW, h),
      Radius.circular(h / 2),
    );
    canvas.drawRRect(
      track,
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
    final grow = over * h * 0.6;
    final w = math.max(h * 0.5, trackW * fill + over * s.width * 0.16);
    final shake = over > 0 ? math.sin(t * 40) * 1.6 * over : 0.0;
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, cy - h / 2 - grow / 2 + shake, w, h + grow),
      Radius.circular((h + grow) / 2),
    );
    if (over > 0) {
      canvas.drawRRect(
        bar.inflate(5),
        Paint()
          ..color = AppColors.gold.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
    }
    canvas.drawRRect(
      bar,
      Paint()
        ..shader = LinearGradient(
          colors: [AppColors.pink, over > 0 ? AppColors.gold : AppColors.lilac],
        ).createShader(bar.outerRect),
    );
    if (over > 0) {
      final p = Paint()
        ..color = Colors.white
        ..strokeWidth = 2.5;
      for (var i = 0; i < 7; i++) {
        final a = -math.pi / 2 + (i - 3) * 0.45 + math.sin(t * 9 + i);
        final base = Offset(w, cy);
        canvas.drawLine(
          base + Offset(math.cos(a), math.sin(a)) * h * 0.6,
          base + Offset(math.cos(a), math.sin(a)) * h * (0.9 + over * 0.6),
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PatiencePainter old) => true;
}
