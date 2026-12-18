import 'package:flutter/material.dart';

import '../../../core/art/art.dart';
import '../../../core/widgets/effects.dart';

/// Pequeña celebración reutilizable: corazones / estrellas flotando y,
/// opcionalmente, confeti.
class MissionCelebration extends StatelessWidget {
  const MissionCelebration({
    super.key,
    this.arts = const [Art.heart, Art.star],
    this.confetti = false,
  });

  final List<Art> arts;
  final bool confetti;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (confetti) const Confetti(),
        for (final a in arts) FloatingArt(art: a, count: 12),
      ],
    ),
  );
}
