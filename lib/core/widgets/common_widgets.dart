import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/art.dart';
import '../services/audio_service.dart';
import '../services/web_refresh_stub.dart'
    if (dart.library.js_interop) '../services/web_refresh_web.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/responsive.dart';

/// Botón discreto de silencio en una esquina superior.
class SoundToggle extends StatelessWidget {
  const SoundToggle({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: AudioService.instance.muted,
    builder: (_, muted, _) => GestureDetector(
      onTap: AudioService.instance.toggleMute,
      child: Container(
        width: context.s(52),
        height: context.s(52),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.35),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Icon(
          muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          color: Colors.white.withValues(alpha: 0.85),
          size: context.s(28),
        ),
      ),
    ),
  );
}

/// Teléfono que vibra con ondas: llamadas simuladas.
class PhoneRinging extends StatefulWidget {
  const PhoneRinging({super.key, this.size = 150});
  final double size;

  @override
  State<PhoneRinging> createState() => _PhoneRingingState();
}

class _PhoneRingingState extends State<PhoneRinging>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s(widget.size);
    return SizedBox(
      width: s * 1.4,
      height: s * 1.2,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final shake =
              math.sin(_c.value * math.pi * 8) * 0.16 * (1 - _c.value * 0.3);
          return Stack(
            alignment: Alignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                Opacity(
                  opacity: (1 - ((_c.value + i / 3) % 1)).clamp(0, 1) * 0.6,
                  child: Container(
                    width: s * (0.7 + ((_c.value + i / 3) % 1) * 0.7),
                    height: s * (0.7 + ((_c.value + i / 3) % 1) * 0.7),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.green, width: 3),
                    ),
                  ),
                ),
              Transform.rotate(
                angle: shake,
                child: ArtIcon(Art.phone, size: s * 0.9),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Puntos de carga animados.
class LoadingDots extends StatefulWidget {
  const LoadingDots({super.key, this.size = 18, this.color = AppColors.gold});
  final double size;
  final Color color;

  @override
  State<LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<LoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s(widget.size);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: s * 0.3),
              child: Transform.translate(
                offset: Offset(
                  0,
                  -math.sin(((_c.value * 3 - i) % 3).clamp(0, 1) * math.pi) * s,
                ),
                child: Container(
                  width: s,
                  height: s,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Caja de regalo con movimiento sutil y saltos ocasionales.
class JumpingGift extends StatefulWidget {
  const JumpingGift({super.key, this.size = 300, this.celebrate = false});
  final double size;
  final bool celebrate;

  @override
  State<JumpingGift> createState() => _JumpingGiftState();
}

class _JumpingGiftState extends State<JumpingGift>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s(widget.size);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = _c.value;
        // Pequeño salto con inclinación cerca del 70 % del ciclo (y más rápido al celebrar).
        double hop = 0, tilt = math.sin(t * 2 * math.pi) * 0.03;
        final phase = widget.celebrate ? (t * 3) % 1 : (t - 0.7) / 0.15;
        if (phase > 0 && phase < 1) {
          hop = math.sin(phase * math.pi) * s * (widget.celebrate ? 0.22 : 0.1);
          tilt += math.sin(phase * math.pi * 3) * 0.08;
        }
        final breathe = 1 + math.sin(t * 2 * math.pi * 2) * 0.012;
        return SizedBox(
          width: s * 1.5,
          height: s * 1.25,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: _Sparkles(t: t, size: s),
              ),
              Transform.translate(
                offset: Offset(0, -hop),
                child: Transform.rotate(
                  angle: tilt,
                  child: Transform.scale(
                    scale: breathe,
                    child: ArtIcon(Art.giftBox, size: s),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Sparkles extends StatelessWidget {
  const _Sparkles({required this.t, required this.size});
  final double t;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SparklePainter(t, size));
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.t, this.s);
  final double t;
  final double s;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + 0.4;
      final rr = s * (0.62 + 0.08 * (i % 3));
      final tw = (math.sin(2 * math.pi * (t * 4 + i / 8)) + 1) / 2;
      final p = c + Offset(math.cos(a) * rr * 1.1, math.sin(a) * rr * 0.9);
      paintStar(
        canvas,
        Rect.fromCenter(
          center: p,
          width: s * 0.09 * (0.4 + tw),
          height: s * 0.09 * (0.4 + tw),
        ),
        0,
      );
    }
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.t != t;
}

/// Texto grande animado con rebote (para titulares).
class BigPop extends StatelessWidget {
  const BigPop(
    this.text, {
    super.key,
    this.size = 60,
    this.color = AppColors.gold,
  });
  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 900),
    curve: Curves.elasticOut,
    builder: (_, v, child) => Transform.scale(
      scale: 0.3 + 0.7 * v,
      child: Opacity(opacity: v.clamp(0, 1), child: child),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppText.title(context.s(size), color: color),
      ),
    ),
  );
}

/// Botón discreto (solo web) que borra la caché y recarga la última versión.
class RefreshButton extends StatelessWidget {
  const RefreshButton({super.key});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: hardRefresh,
    child: Container(
      width: context.s(52),
      height: context.s(52),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.black.withValues(alpha: 0.35),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Icon(
        Icons.refresh_rounded,
        color: Colors.white.withValues(alpha: 0.85),
        size: context.s(28),
      ),
    ),
  );
}
