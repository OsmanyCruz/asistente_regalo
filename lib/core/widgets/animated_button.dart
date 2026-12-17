import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_assets.dart';
import '../services/audio_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/responsive.dart';

/// Botón 3D con sombra inferior, hundimiento, rebote, sonido y háptica suave.
class BounceButton extends StatefulWidget {
  const BounceButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = AppColors.pink,
    this.fontSize = 28,
    this.height = 76,
    this.minWidth = 0,
    this.enabled = true,
    this.sfx = Sfx.button,
    this.leading,
  });

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final double fontSize;
  final double height;
  final double minWidth;
  final bool enabled;
  final Sfx sfx;
  final Widget? leading;

  @override
  State<BounceButton> createState() => _BounceButtonState();
}

class _BounceButtonState extends State<BounceButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 110),
    reverseDuration: const Duration(milliseconds: 420),
  );
  bool _locked = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool get _active => widget.enabled && widget.onTap != null;

  void _down() {
    if (!_active) return;
    _c.forward();
  }

  void _release() {
    // El rebote se consigue con una curva elástica al volver.
    _c.reverse();
  }

  void _fire() {
    if (!_active || _locked) return;
    _locked = true;
    Future<void>.delayed(
      const Duration(milliseconds: 450),
      () => _locked = false,
    );
    AudioService.instance.sfx(widget.sfx);
    HapticFeedback.lightImpact();
    widget.onTap!.call();
  }

  @override
  Widget build(BuildContext context) {
    final h = context.s(widget.height);
    final depth = h * 0.12;
    final base = _active ? widget.color : Colors.grey.shade600;
    final dark = HSLColor.fromColor(base)
        .withLightness((HSLColor.fromColor(base).lightness * 0.62).clamp(0, 1))
        .toColor();
    final light = HSLColor.fromColor(base)
        .withLightness(
          (HSLColor.fromColor(base).lightness * 1.18).clamp(0, 0.92),
        )
        .toColor();
    final radius = BorderRadius.circular(h * 0.36);

    return Semantics(
      button: true,
      enabled: _active,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _down(),
        onTapUp: (_) {
          _release();
          _fire();
        },
        onTapCancel: _release,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final p = Curves.easeOut.transform(_c.value);
            // rebote al soltar
            final bounce = _c.status == AnimationStatus.reverse
                ? Curves.elasticOut.transform(1 - _c.value)
                : 0.0;
            final scale = 1 - 0.04 * p + 0.05 * bounce * (1 - p);
            return Transform.scale(
              scale: scale,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: context.s(widget.minWidth),
                ),
                child: IntrinsicWidth(
                  child: Container(
                    height: h + depth,
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      color: dark,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: Offset(0, depth * 0.9),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: depth * p,
                          height: h,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: radius,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [light, base],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                                width: 2,
                              ),
                            ),
                            padding: EdgeInsets.symmetric(horizontal: h * 0.45),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.leading != null) ...[
                                  widget.leading!,
                                  SizedBox(width: h * 0.15),
                                ],
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      widget.label,
                                      maxLines: 1,
                                      style: AppText.title(
                                        context.s(widget.fontSize),
                                        weight: 650,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // brillo superior
                        Positioned(
                          left: h * 0.3,
                          right: h * 0.3,
                          top: depth * p + h * 0.07,
                          height: h * 0.14,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(h),
                                color: Colors.white.withValues(alpha: 0.28),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
