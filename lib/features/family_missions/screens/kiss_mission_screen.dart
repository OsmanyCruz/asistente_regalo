import 'package:flutter/material.dart';

import '../../../core/art/art.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/effects.dart';
import '../config/family_missions_strings.dart';
import '../widgets/mission_bits.dart';
import '../widgets/mission_confirmation.dart';
import '../widgets/mission_presentation.dart';
import '../widgets/mission_scene.dart';

/// Misión 1: un besito para papá.
class KissMissionScreen extends StatefulWidget {
  const KissMissionScreen({super.key, required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<KissMissionScreen> createState() => _KissMissionScreenState();
}

class _KissMissionScreenState extends State<KissMissionScreen> {
  bool _confirm = false;

  @override
  void initState() {
    super.initState();
    AudioService.instance.sfx(Sfx.magic, volume: 0.7);
  }

  @override
  Widget build(BuildContext context) => MissionScene(
    child: Stack(
      fit: StackFit.expand,
      children: [
        const FloatingArt(art: Art.heart, count: 12),
        _confirm
            ? MissionConfirmation(
                prompt: M.m1Prompt,
                scanMessage: M.m1Scan,
                scanDone: M.m1Done,
                successLines: M.m1Success,
                color: AppColors.pink,
                onComplete: widget.onComplete,
              )
            : MissionPresentation(
                label: M.m1Label,
                title: M.m1Title,
                lines: M.m1Lines,
                button: M.done,
                onLine: (i) {
                  final a = AudioService.instance;
                  a.sfx(i == 2 ? Sfx.bubbles : Sfx.select, volume: 0.7);
                },
                hero: PulseScale(
                  amount: 0.1,
                  child: SizedBox(
                    width: 300,
                    height: 300,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ArtIcon(Art.heart, size: 280),
                        const Positioned(
                          top: 10,
                          right: 0,
                          child: Text('💋', style: TextStyle(fontSize: 70)),
                        ),
                      ],
                    ),
                  ),
                ),
                onButton: () => setState(() => _confirm = true),
              ),
      ],
    ),
  );
}
