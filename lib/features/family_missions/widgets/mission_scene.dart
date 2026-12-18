import 'package:flutter/material.dart';

import '../../../core/theme/responsive.dart';
import '../../../core/widgets/scene_background.dart';

/// Fondo + márgenes comunes de las pantallas de misión.
class MissionScene extends StatelessWidget {
  const MissionScene({
    super.key,
    required this.child,
    this.style = BgStyle.finale,
    this.snow = true,
    this.lights = true,
    this.tint,
    this.padding = 30,
  });

  final Widget child;
  final BgStyle style;
  final bool snow;
  final bool lights;

  /// Oscurece o tiñe el fondo (misiones de suspenso).
  final Color? tint;
  final double padding;

  @override
  Widget build(BuildContext context) => SceneBackground(
    style: style,
    snow: snow,
    lights: lights,
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (tint != null) ColoredBox(color: tint!),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.all(context.s(padding)),
            child: child,
          ),
        ),
      ],
    ),
  );
}
