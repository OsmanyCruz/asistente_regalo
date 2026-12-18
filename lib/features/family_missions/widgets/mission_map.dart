import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/responsive.dart';
import '../../../core/widgets/animated_dialogue.dart';
import '../../../core/widgets/common_widgets.dart';
import '../config/family_missions_config.dart';
import '../config/family_missions_strings.dart';
import '../family_missions_controller.dart';
import '../models/mission_status.dart';
import 'mission_gift.dart';

/// Mapa de aventura con las seis misiones: camino de estrellas que se ilumina,
/// regalos numerados y candados. No enseña nada de las misiones bloqueadas.
class MissionMap extends StatefulWidget {
  const MissionMap({
    super.key,
    required this.controller,
    required this.onOpen,
    this.banner,
    this.celebrate = false,
  });

  final FamilyMissionsController controller;
  final void Function(int index) onOpen;

  /// Texto destacado temporal sobre el mapa (p. ej. «¡ÚLTIMA MISIÓN…»).
  final String? banner;

  /// Ilumina los seis regalos en cascada (al terminar todas las misiones).
  final bool celebrate;

  @override
  State<MissionMap> createState() => _MissionMapState();
}

class _MissionMapState extends State<MissionMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();
  final Map<int, double> _shake = {};
  String? _cheat;
  Timer? _cheatTimer;
  Timer? _shakeTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _cheatTimer?.cancel();
    _shakeTimer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _tap(int i) {
    final st = widget.controller.statusOf(i);
    if (st == MissionStatus.locked) {
      AudioService.instance.sfx(Sfx.incorrect, volume: 0.7);
      _shake[i] = 0;
      _shakeTimer?.cancel();
      _shakeTimer = Timer.periodic(const Duration(milliseconds: 30), (t) {
        if (!mounted) return t.cancel();
        setState(() {
          _shake[i] = (_shake[i]! + 0.06);
          if (_shake[i]! >= 1) {
            _shake.remove(i);
            t.cancel();
          }
        });
      });
      setState(() => _cheat = M.noCheating.join('\n'));
      _cheatTimer?.cancel();
      _cheatTimer = Timer(const Duration(milliseconds: 3200), () {
        if (mounted) setState(() => _cheat = null);
      });
    } else if (st != MissionStatus.completed) {
      AudioService.instance.sfx(Sfx.select);
      widget.onOpen(i);
    }
  }

  /// Posición normalizada (0..1) del regalo [i].
  Offset _pos(int i, bool portrait) {
    final f = i / 5;
    if (portrait) {
      return Offset(i.isEven ? 0.28 : 0.72, 0.1 + 0.8 * f);
    }
    return Offset(0.09 + 0.82 * f, i.isEven ? 0.68 : 0.32);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final portrait = context.isPortrait;
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(top: context.s(8)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              M.mapTitle,
              style: AppText.title(context.s(42), color: AppColors.gold),
            ),
          ),
        ),
        SizedBox(height: context.s(4)),
        Text(
          M.progress(c.completedCount),
          style: AppText.title(context.s(26), color: AppColors.warmWhite),
        ),
        SizedBox(height: context.s(6)),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth, h = box.maxHeight;
              final giftSize = portrait
                  ? math.min(w * 0.34, h * 0.17)
                  : math.min(w * 0.15, h * 0.42);
              final pts = [
                for (var i = 0; i < 6; i++)
                  Offset(_pos(i, portrait).dx * w, _pos(i, portrait).dy * h),
              ];
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _anim,
                      builder: (_, _) => CustomPaint(
                        painter: _PathPainter(pts, [
                          for (var i = 0; i < 6; i++) c.statusOf(i),
                        ], _anim.value),
                      ),
                    ),
                  ),
                  for (var i = 0; i < 6; i++)
                    Positioned(
                      left: pts[i].dx - giftSize / 2,
                      top: pts[i].dy - giftSize / 2,
                      width: giftSize,
                      height: giftSize * 1.5,
                      child: GestureDetector(
                        key: ValueKey('mission-gift-$i'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _tap(i),
                        child: _glow(
                          i,
                          MissionGift(
                            number: i + 1,
                            status: c.statusOf(i),
                            size: giftSize,
                            anim: _anim,
                            phase: widget.celebrate ? i / 6 : i * 0.17,
                            shake: _shake[i] ?? 1,
                            label: c.statusOf(i) == MissionStatus.completed
                                ? familyMissions[i].person
                                : null,
                          ),
                        ),
                      ),
                    ),
                  if (_cheat != null)
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: context.s(6)),
                        child: GlassPanel(
                          color: AppColors.red,
                          child: Text(
                            _cheat!,
                            textAlign: TextAlign.center,
                            style: AppText.title(
                              context.s(portrait ? 22 : 26),
                              color: AppColors.warmWhite,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (widget.banner != null) ...[
                    // Fondo oscuro: el texto dorado no se pierde entre los regalos.
                    Positioned.fill(
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: 0.72),
                      ),
                    ),
                    Center(
                      child: Padding(
                        padding: EdgeInsets.all(context.s(16)),
                        child: GlassPanel(
                          color: AppColors.night,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: BigPop(
                              widget.banner!,
                              key: ValueKey(widget.banner),
                              size: portrait ? 40 : 54,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Destello del regalo recién desbloqueado.
  Widget _glow(int i, Widget child) {
    if (widget.controller.lastUnlocked != i) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: DevConfig.dur(900),
      curve: Curves.elasticOut,
      builder: (_, v, c) => Transform.scale(scale: v, child: c),
      child: child,
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.pts, this.status, this.t);
  final List<Offset> pts;
  final List<MissionStatus> status;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < pts.length - 1; i++) {
      final a = pts[i], b = pts[i + 1];
      final lit = status[i] == MissionStatus.completed;
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      final ctrl = Offset(
        mid.dx,
        mid.dy + (i.isEven ? -1 : 1) * size.shortestSide * 0.12,
      );
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, b.dx, b.dy);
      final metric = path.computeMetrics().first;
      final n = (metric.length / 26).floor();
      for (var k = 1; k < n; k++) {
        final tan = metric.getTangentForOffset(metric.length * k / n)!;
        final twinkle = 0.5 + 0.5 * math.sin((t * 2 + k * 0.4) * math.pi);
        final p = Paint()
          ..color = lit
              ? AppColors.gold.withValues(alpha: 0.6 + 0.4 * twinkle)
              : Colors.white.withValues(alpha: 0.16);
        final r = lit ? 5.0 + 2 * twinkle : 3.0;
        _star(canvas, tan.position, r, p);
      }
    }
  }

  void _star(Canvas canvas, Offset c, double r, Paint p) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final q = c + Offset(math.cos(a), math.sin(a)) * rad;
      i == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
    }
    path.close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_PathPainter old) => true;
}
