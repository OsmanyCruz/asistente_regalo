import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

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
import '../../core/widgets/effects.dart';
import '../../core/widgets/scene_background.dart';
import '../adventure/adventure_controller.dart';
import 'mom_counter.dart';

enum _Kind { normal, overflow, tiny, infiniteCount, infiniteHeart }

const _kinds = [
  _Kind.normal,
  _Kind.normal,
  _Kind.normal,
  _Kind.overflow,
  _Kind.tiny,
  _Kind.infiniteCount,
  _Kind.infiniteHeart,
];
const _durations = [1300, 1300, 1300, 3000, 2000, 2300, 3800];
const _colors = [
  AppColors.pink,
  AppColors.lilac,
  AppColors.ice,
  AppColors.gold,
  AppColors.green,
  AppColors.red,
  AppColors.pink,
];

enum _Phase { processing, rows, end }

class DetectorReportScreen extends StatefulWidget {
  const DetectorReportScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<DetectorReportScreen> createState() => _DetectorReportScreenState();
}

class _DetectorReportScreenState extends State<DetectorReportScreen> {
  _Phase _phase = _Phase.processing;
  int _revealed = 0;
  bool _hearts = false;
  bool _endDone = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _wait(int ms) async {
    await Future<void>.delayed(DevConfig.dur(ms));
    while (!_disposed && AppPause.paused) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  }

  Future<void> _run() async {
    await _wait(500);
    for (var i = 0; i < _kinds.length; i++) {
      if (_disposed) return;
      setState(() => _revealed = i + 1);
      final a = AudioService.instance;
      switch (_kinds[i]) {
        case _Kind.infiniteHeart:
          a.playMusic(Music.finale);
          a.sfx(Sfx.heartbeat);
          Timer(DevConfig.dur(1800), () {
            if (!_disposed) {
              a.sfx(Sfx.magic);
              setState(() => _hearts = true);
            }
          });
        case _Kind.overflow:
          a.sfx(Sfx.star);
          Timer(DevConfig.dur(1300), () => a.sfx(Sfx.bounce));
        case _Kind.infiniteCount:
          a.sfx(Sfx.counter);
        default:
          a.sfx(Sfx.collect);
      }
      await _wait(_durations[i] + 450);
    }
    await _wait(1200);
    if (_disposed) return;
    AudioService.instance.sfx(Sfx.victory, volume: 0.7);
    setState(() => _phase = _Phase.end);
  }

  @override
  Widget build(BuildContext context) {
    return SceneBackground(
      style: _hearts ? BgStyle.finale : BgStyle.scanner,
      snow: _hearts,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_hearts) const FloatingArt(art: Art.heart, count: 30),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.s(40),
                context.s(24),
                context.s(40),
                context.s(24),
              ),
              child: _phase == _Phase.processing
                  ? Narrator(
                      key: const ValueKey('proc'),
                      lines: S.reportProcessing,
                      size: 40,
                      onDone: () {
                        setState(() => _phase = _Phase.rows);
                        _run();
                      },
                    )
                  : _body(context),
            ),
          ),
          if (_phase == _Phase.end)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.5),
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.all(context.s(40)),
                    child: Column(
                      children: [
                        Expanded(
                          child: Narrator(
                            key: const ValueKey('rep-end'),
                            lines: S.reportEnd,
                            size: 38,
                            onDone: () => setState(() => _endDone = true),
                          ),
                        ),
                        SizedBox(
                          height: context.s(120),
                          child: _endDone
                              ? DelayedReveal(
                                  child: BounceButton(
                                    label: S.toPlay,
                                    color: AppColors.red,
                                    fontSize: 34,
                                    height: 84,
                                    minWidth: 360,
                                    onTap: () => widget.controller.advance(
                                      AdventureStage.detectorReport,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    Widget row(int i) => Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: context.s(5),
          horizontal: context.s(6),
        ),
        child: _revealed > i
            ? _ReportRow(
                key: ValueKey('row$i'),
                kind: _kinds[i],
                emoji: S.reportRows[i].$1,
                label: S.reportRows[i].$2,
                color: _colors[i],
                durationMs: _durations[i],
              )
            : const SizedBox.shrink(),
      ),
    );
    final portrait = context.isPortrait;
    return Column(
      children: [
        Text(
          S.reportTitle,
          textAlign: TextAlign.center,
          style: AppText.title(
            context.s(portrait ? 40 : 46),
            color: AppColors.gold,
          ),
        ),
        SizedBox(height: context.s(6)),
        Expanded(
          child: portrait
              ? Column(children: [for (var i = 0; i < 7; i++) row(i)])
              : Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [for (var i = 0; i < 4; i++) row(i)],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          for (var i = 4; i < 7; i++) row(i),
                          const Expanded(child: SizedBox.shrink()),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ReportRow extends StatefulWidget {
  const _ReportRow({
    super.key,
    required this.kind,
    required this.emoji,
    required this.label,
    required this.color,
    required this.durationMs,
  });
  final _Kind kind;
  final String emoji;
  final String label;
  final Color color;
  final int durationMs;

  @override
  State<_ReportRow> createState() => _ReportRowState();
}

class _ReportRowState extends State<_ReportRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: DevConfig.dur(widget.durationMs),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// (relleno 0..1, desbordamiento 0..1, texto)
  (double, double, String) _values(double t) {
    switch (widget.kind) {
      case _Kind.normal:
        final p = Curves.easeOut.transform(t);
        return (p, 0, '${(p * 100).round()} %');
      case _Kind.overflow:
        if (t < 0.4) {
          final p = Curves.easeOut.transform(t / 0.4);
          return (p, 0, '${(p * 100).round()} %');
        }
        final o = Curves.easeInOut.transform((t - 0.4) / 0.6);
        return (1, o, '${(100 + 899 * o).round()} %');
      case _Kind.tiny:
        double p;
        if (t < 0.45) {
          p = Curves.easeOut.transform(t / 0.45) * 0.35;
        } else if (t < 0.8) {
          p = 0.35 - (Curves.easeIn.transform((t - 0.45) / 0.35)) * 0.33;
        } else {
          p = 0.02;
        }
        return (p, 0, '${math.max(2, (p * 100).round())} %');
      case _Kind.infiniteCount:
        if (t < 0.78) {
          final v = (math.pow(t / 0.78, 3) * 99999).round();
          return (math.min(1, t / 0.78), 0, formatCount(v));
        }
        return (1, 0, '∞');
      case _Kind.infiniteHeart:
        final p = Curves.easeOut.transform((t / 0.4).clamp(0, 1));
        return (
          p,
          ((t - 0.4) / 0.6).clamp(0, 1),
          p < 1 ? '${(p * 100).round()} %' : '∞',
        );
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) {
      final (fill, over, text) = _values(_c.value);
      final heart = widget.kind == _Kind.infiniteHeart && over > 0;
      return LayoutBuilder(
        builder: (context, box) {
          final h = box.maxHeight.clamp(30.0, 160.0);
          return Container(
            padding: EdgeInsets.symmetric(
              horizontal: h * 0.18,
              vertical: h * 0.08,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(h * 0.28),
              border: Border.all(
                color: widget.color.withValues(alpha: 0.6),
                width: 2,
              ),
            ),
            child: Row(
              children: [
                Text(widget.emoji, style: TextStyle(fontSize: h * 0.42)),
                SizedBox(width: h * 0.15),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          widget.label,
                          style: AppText.body(h * 0.22, weight: 800),
                        ),
                      ),
                      SizedBox(height: h * 0.06),
                      SizedBox(
                        height: h * 0.3,
                        child: heart
                            ? _HeartBurst(t: over, h: h * 0.3)
                            : CustomPaint(
                                size: Size.infinite,
                                painter: _BarPainter(
                                  fill,
                                  widget.kind == _Kind.overflow ? over : 0,
                                  widget.color,
                                  widget.kind == _Kind.tiny,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width:
                      h * 0.2 + (widget.kind == _Kind.overflow ? h * 0.35 : 0),
                ),
                SizedBox(
                  width: h * 1.35,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: heart
                        ? Text(
                            S.infinite,
                            style: AppText.title(
                              h * 0.42,
                              color: AppColors.pink,
                            ),
                          )
                        : Text(
                            text,
                            style: AppText.title(h * 0.4, color: widget.color),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.fill, this.over, this.color, this.tiny);
  final double fill;
  final double over;
  final Color color;
  final bool tiny;

  @override
  void paint(Canvas canvas, Size s) {
    final track = RRect.fromRectAndRadius(
      Offset.zero & s,
      Radius.circular(s.height / 2),
    );
    canvas.drawRRect(
      track,
      Paint()..color = Colors.white.withValues(alpha: 0.14),
    );
    final grow = over * s.height * 0.5;
    final extra = over * s.width * 0.22;
    final w = math.max(s.height * 0.4, s.width * fill + extra);
    final r = Rect.fromLTWH(0, -grow / 2, w, s.height + grow);
    final shake = over > 0 ? math.sin(over * 60) * 2 : 0.0;
    final bar = RRect.fromRectAndRadius(
      r.shift(Offset(0, shake)),
      Radius.circular(r.height / 2),
    );
    if (over > 0) {
      canvas.drawRRect(
        bar.inflate(6),
        Paint()
          ..color = color.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
    canvas.drawRRect(
      bar,
      Paint()
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0.8),
            color,
            Colors.white.withValues(alpha: 0.9),
          ],
        ).createShader(r),
    );
    // chispas al romper el límite
    if (over > 0) {
      final p = Paint()..color = Colors.white;
      for (var i = 0; i < 7; i++) {
        final a = -math.pi / 2 + (i - 3) * 0.45 + math.sin(over * 20 + i);
        final base = Offset(w, s.height / 2);
        canvas.drawLine(
          base + Offset(math.cos(a), math.sin(a)) * s.height * 0.6,
          base + Offset(math.cos(a), math.sin(a)) * s.height * (0.9 + over),
          p..strokeWidth = 2.5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.fill != fill || old.over != over;
}

class _HeartBurst extends StatelessWidget {
  const _HeartBurst({required this.t, required this.h});
  final double t;
  final double h;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      const n = 9;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < n; i++)
            Positioned(
              left: box.maxWidth * i / n,
              top:
                  -h *
                  0.4 *
                  math.sin(((t * 2 - i * 0.07).clamp(0, 1)) * math.pi),
              child: Opacity(
                opacity: (t * 3 - i * 0.2).clamp(0, 1).toDouble(),
                child: ArtIcon(Art.heart, size: h * 1.3),
              ),
            ),
        ],
      );
    },
  );
}
