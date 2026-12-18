import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/art/art.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/responsive.dart';
import '../../../core/widgets/animated_button.dart';
import '../../../core/widgets/animated_dialogue.dart';
import '../../../core/widgets/effects.dart';
import '../../../core/widgets/scene_background.dart';
import '../../adventure/adventure_controller.dart';
import '../config/family_missions_strings.dart';
import '../widgets/santa_envelope.dart';

/// Carta de Santa: apertura del sobre y texto progresivo sobre papel navideño.
class SantaLetterScreen extends StatefulWidget {
  const SantaLetterScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<SantaLetterScreen> createState() => _SantaLetterScreenState();
}

class _SantaLetterScreenState extends State<SantaLetterScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: DevConfig.dur(1800),
  );
  bool _letter = false;
  bool _ready = false;
  bool _pressed = false;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    AudioService.instance.sfx(Sfx.whoosh);
    _open.forward().whenComplete(() {
      AudioService.instance.sfx(Sfx.magic);
      _t = Timer(DevConfig.dur(500), () {
        if (mounted) setState(() => _letter = true);
      });
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _open.dispose();
    super.dispose();
  }

  Widget _paper(BuildContext context) => Column(
    children: [
      Expanded(
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(context.s(26)),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF8E1F30), Color(0xFF5E1020)],
            ),
            border: Border.all(color: AppColors.gold, width: 5),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withValues(alpha: 0.35),
                blurRadius: 30,
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(
                child: FloatingArt(art: Art.star, count: 8),
              ),
              Positioned(
                left: 6,
                top: 6,
                child: ArtIcon(Art.ornament, size: context.s(54)),
              ),
              Positioned(
                right: 6,
                top: 6,
                child: ArtIcon(Art.ornament, size: context.s(54)),
              ),
              Positioned(
                left: 8,
                bottom: 8,
                child: ArtIcon(
                  Art.tree,
                  size: context.s(context.isPortrait ? 70 : 100),
                ),
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: ArtIcon(
                  Art.candyCane,
                  size: context.s(context.isPortrait ? 70 : 100),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.s(context.isPortrait ? 30 : 120),
                  vertical: context.s(24),
                ),
                child: Narrator(
                  key: const ValueKey('santa-letter'),
                  lines: M.letter,
                  size: 34,
                  panel: false,
                  bold: true,
                  onLine: (i) => AudioService.instance.sfx(
                    i == 0 ? Sfx.jingle : Sfx.select,
                    volume: 0.5,
                  ),
                  onDone: () => setState(() => _ready = true),
                ),
              ),
            ],
          ),
        ),
      ),
      SizedBox(
        height: context.s(110),
        child: _ready
            ? DelayedReveal(
                child: BounceButton(
                  label: M.accept,
                  color: AppColors.green,
                  fontSize: 32,
                  minWidth: 380,
                  onTap: () {
                    if (_pressed) return;
                    _pressed = true;
                    widget.controller.advance(AdventureStage.santaLetter);
                  },
                ),
              )
            : null,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => SceneBackground(
    style: BgStyle.finale,
    snow: true,
    lights: true,
    child: SafeArea(
      child: Padding(
        padding: EdgeInsets.all(context.s(28)),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          child: _letter
              ? _paper(context)
              : Center(
                  key: const ValueKey('env'),
                  child: FittedBox(
                    child: AnimatedBuilder(
                      animation: _open,
                      builder: (_, _) => SantaEnvelope(
                        open: Curves.easeInOut.transform(_open.value),
                        width: 420,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    ),
  );
}
