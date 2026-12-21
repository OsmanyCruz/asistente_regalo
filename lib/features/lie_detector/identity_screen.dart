import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/art/art.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_config.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/responsive.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/widgets/animated_dialogue.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/effects.dart';
import '../../core/widgets/scene_background.dart';
import '../adventure/adventure_controller.dart';
import '../debug/dev_hooks.dart';
import 'finger_scan.dart';

enum _IPhase { intro, scan, result }

/// Dinámica 3: verificación de identidad (escáner de huella ficticio).
class IdentityScreen extends StatefulWidget {
  const IdentityScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  _IPhase _phase = _IPhase.intro;
  bool _bigShown = false;
  bool _buttonShown = false;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    if (DevHooks.identityPhase == 'scan') _phase = _IPhase.scan;
    DevHooks.identityPhase = null;
    AudioService.instance.sfxBlocked = false;
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  void _after(int ms, VoidCallback f) => _timers.add(
    Timer(DevConfig.dur(ms), () {
      if (mounted) f();
    }),
  );

  Widget _intro(BuildContext context) => Narrator(
    key: const ValueKey('id-intro'),
    lines: S.identityIntro,
    size: 40,
    holdAtEnd: true,
    onDone: () => setState(() => _phase = _IPhase.scan),
  );

  Widget _scan(BuildContext context) => FingerScanner(
    title: S.identityTitle,
    instruction: S.identityInstruction,
    messages: S.identityMessages,
    doneText: S.identityDone,
    lifted: S.identityLifted,
    color: AppColors.ice,
    celebration: const [Art.star],
    onComplete: () => setState(() => _phase = _IPhase.result),
  );

  Widget _result(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const Confetti(),
      Column(
        children: [
          Expanded(
            flex: 3,
            child: Narrator(
              key: const ValueKey('id-result'),
              holdAtEnd: true,
              lines: S.identityResult,
              size: 40,
              onDone: () {
                AudioService.instance.sfx(Sfx.victory, volume: 0.8);
                setState(() => _bigShown = true);
                _after(1500, () => setState(() => _buttonShown = true));
              },
            ),
          ),
          Expanded(
            flex: 3,
            child: Center(
              child: _bigShown
                  ? const BigPop(S.identityBig, size: 64)
                  : const SizedBox.shrink(),
            ),
          ),
          SizedBox(
            height: context.s(120),
            child: _buttonShown
                ? DelayedReveal(
                    child: BounceButton(
                      label: S.toldYou,
                      color: AppColors.red,
                      fontSize: 32,
                      minWidth: 320,
                      onTap: () => widget.controller.advance(
                        AdventureStage.fingerprintScanner,
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => SceneBackground(
    style: BgStyle.scanner,
    snow: false,
    child: SafeArea(
      child: Padding(
        padding: EdgeInsets.all(context.s(30)),
        child: switch (_phase) {
          _IPhase.intro => _intro(context),
          _IPhase.scan => _scan(context),
          _IPhase.result => _result(context),
        },
      ),
    ),
  );
}
