import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_config.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/responsive.dart';
import '../../core/widgets/animated_button.dart';

/// Lógica pura del botón fugitivo (testeable).
class RunawayLogic {
  RunawayLogic({this._escapes});
  final int? _escapes;
  int attempts = 0;

  int get escapes => _escapes ?? AppConfig.runawayEscapes;
  bool get canSelect => attempts >= escapes;

  /// Nuevo contacto físico. Devuelve el índice de escape (0..n-1) o null si
  /// ya puede seleccionarse.
  int? onPointerDown() {
    if (attempts < escapes) return attempts++;
    return null;
  }
}

/// Elige una posición segura (esquina superior izquierda) dentro de [arena],
/// sin solapar [avoid] y lejos de [current].
Offset pickSafeSpot({
  required Size arena,
  required Size button,
  required List<Rect> avoid,
  required Offset current,
  required math.Random rnd,
  double margin = 10,
  int tries = 80,
}) {
  final maxX = math.max(0.0, arena.width - button.width - margin);
  final maxY = math.max(0.0, arena.height - button.height - margin);
  final minX = math.min(margin, maxX);
  final minY = math.min(margin, maxY);
  final minDist =
      math.sqrt(arena.width * arena.width + arena.height * arena.height) * 0.5;
  Offset? best;
  var bestDist = -1.0;
  for (var i = 0; i < tries; i++) {
    final o = Offset(
      minX + rnd.nextDouble() * (maxX - minX),
      minY + rnd.nextDouble() * (maxY - minY),
    );
    final r = (o & button).inflate(8);
    if (avoid.any(r.overlaps)) continue;
    final d = (o - current).distance;
    if (d >= minDist) return o;
    if (d > bestDist) {
      bestDist = d;
      best = o;
    }
  }
  return best ?? current;
}

/// Zona de juego con los tres botones. "A mí" huye al ser tocado.
class RunawayArena extends StatefulWidget {
  const RunawayArena({
    super.key,
    required this.logic,
    required this.onMe,
    required this.onMom,
    required this.onOsmany,
    required this.onEscape,
    this.random,
    this.anchor,
  });

  /// Zona (en coordenadas de esta capa) donde se apilan los botones; si es null
  /// se usa toda la capa.
  final Rect? anchor;

  final RunawayLogic logic;
  final VoidCallback onMe;
  final VoidCallback onMom;
  final VoidCallback onOsmany;
  final ValueChanged<int> onEscape;
  final math.Random? random;

  @override
  State<RunawayArena> createState() => _RunawayArenaState();
}

class _RunawayArenaState extends State<RunawayArena> {
  late final math.Random _rnd = widget.random ?? math.Random();
  Offset? _pos;
  bool _fled = false;
  Timer? _cooldown;

  @override
  void dispose() {
    _cooldown?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final bh = context.s(76) * 1.12;
      final anchor = widget.anchor ?? (Offset.zero & box.biggest);
      final bw = context.isPortrait
          ? math.min(anchor.width * 0.6, context.s(300))
          : math.min(anchor.width * 0.42, context.s(440));
      final btn = Size(bw, bh);
      // Orden: mamá, Osmany y por último «A mí»; juntos, centrados en la zona.
      final gap = bh * 0.3;
      final row = bh + gap;
      final blockH = bh * 3 + gap * 2;
      final top = anchor.top + math.max(0.0, (anchor.height - blockH) / 2);
      final left = context.isPortrait
          ? anchor.left + (anchor.width - bw) / 2
          : anchor.left;
      final momRect = Offset(left, top) & btn;
      final osmRect = Offset(left, top + row) & btn;
      final home = Offset(left, top + row * 2);
      // Zona por la que puede huir: toda la pantalla bajo el cuadro de texto.
      final roam = widget.anchor == null
          ? anchor
          : Rect.fromLTRB(8, anchor.top, box.maxWidth - 8, box.maxHeight - 8);
      _pos ??= home;
      final pos = _pos!;

      void flee(bool hover, [Offset? cursor]) {
        if (hover && _cooldown?.isActive == true) return;
        final idx = widget.logic.onPointerDown();
        _fled = idx != null;
        if (idx == null) return;
        _cooldown = Timer(const Duration(milliseconds: 260), () {});
        final r = context.s(230);
        final avoid = <Rect>[
          momRect.shift(-roam.topLeft),
          osmRect.shift(-roam.topLeft),
          if (cursor != null)
            Rect.fromCircle(center: cursor - roam.topLeft, radius: r),
        ];
        final next =
            pickSafeSpot(
              arena: roam.size,
              button: btn,
              avoid: avoid,
              current: pos - roam.topLeft,
              rnd: _rnd,
            ) +
            roam.topLeft;
        setState(() => _pos = next);
        AudioService.instance.sfx(Sfx.escape);
        AudioService.instance.sfx(Sfx.bounce, volume: 0.6);
        widget.onEscape(idx);
      }

      return MouseRegion(
        hitTestBehavior: HitTestBehavior.translucent,
        // Ratón: huye mucho antes de que llegue el cursor.
        onHover: (e) {
          if (e.kind != PointerDeviceKind.mouse || widget.logic.canSelect) {
            return;
          }
          final zone = (pos & btn).inflate(context.s(190));
          if (zone.contains(e.localPosition)) flee(true, e.localPosition);
        },
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            Positioned(
              left: momRect.left,
              top: momRect.top,
              width: bw,
              child: BounceButton(
                label: '👩 A mi mamá',
                color: AppColors.magic,
                onTap: widget.onMom,
              ),
            ),
            Positioned(
              left: osmRect.left,
              top: osmRect.top,
              width: bw,
              child: BounceButton(
                label: '😎 A Osmany',
                color: AppColors.green,
                onTap: widget.onOsmany,
              ),
            ),
            AnimatedPositioned(
              duration: DevConfig.dur(380),
              curve: Curves.easeOutCubic,
              left: pos.dx,
              top: pos.dy,
              width: bw,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) {
                  // Con ratón ya huyó al acercarse; el clic no cuenta como intento.
                  if (e.kind == PointerDeviceKind.mouse) {
                    _fled = false;
                    return;
                  }
                  flee(false);
                },
                child: BounceButton(
                  label: '🎀 A mí',
                  color: AppColors.pink,
                  // El toque que provocó la huida nunca selecciona.
                  onTap: () {
                    if (_fled || !widget.logic.canSelect) {
                      _fled = false;
                      return;
                    }
                    widget.onMe();
                  },
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
