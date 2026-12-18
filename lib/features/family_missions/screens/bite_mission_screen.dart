import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/responsive.dart';
import '../../../core/widgets/animated_button.dart';
import '../../../core/widgets/animated_dialogue.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/scene_background.dart';
import '../../finale/animated_radar.dart';
import '../config/family_missions_strings.dart';
import '../widgets/mission_confirmation.dart';
import '../widgets/mission_presentation.dart';
import '../widgets/mission_scene.dart';

enum _B { intro, spy, big, confirm }

/// Misión 4: «mamá en peligro». Empieza como misión ultrasecreta y no
/// anticipa la broma (nada de dientes ni mordidas hasta el final).
class BiteMissionScreen extends StatefulWidget {
  const BiteMissionScreen({super.key, required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<BiteMissionScreen> createState() => _BiteMissionScreenState();
}

class _BiteMissionScreenState extends State<BiteMissionScreen> {
  _B _p = _B.intro;
  bool _pressed = false;
  bool _ducked = false;

  @override
  void dispose() {
    if (_ducked) AudioService.instance.duck(1);
    super.dispose();
  }

  Widget _spy(BuildContext context) => Column(
    children: [
      Expanded(
        child: Narrator(
          key: const ValueKey('bite-spy'),
          lines: M.m4Spy,
          merge: false,
          size: 42,
          onLine: (_) => AudioService.instance.sfx(Sfx.select, volume: 0.3),
          onDone: () {
            Future<void>.delayed(const Duration(milliseconds: 1400), () {
              if (mounted) {
                AudioService.instance.sfx(Sfx.heartbeat, volume: 0.8);
                setState(() => _p = _B.big);
              }
            });
          },
        ),
      ),
    ],
  );

  Widget _big(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Expanded(
        flex: 5,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: context.s(900)),
              child: BigPop(M.m4Big, size: 68, color: AppColors.gold),
            ),
          ),
        ),
      ),
      Expanded(
        flex: 2,
        child: Center(
          child: DelayedReveal(
            delay: const Duration(milliseconds: 900),
            child: GlassPanel(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  M.m4Small,
                  style: AppText.title(
                    context.s(28),
                    color: AppColors.warmWhite,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      SizedBox(
        height: context.s(120),
        child: DelayedReveal(
          delay: const Duration(milliseconds: 1600),
          child: BounceButton(
            label: M.done,
            color: AppColors.green,
            fontSize: 32,
            minWidth: 340,
            onTap: () {
              if (_pressed) return;
              _pressed = true;
              AudioService.instance.duck(1);
              _ducked = false;
              setState(() => _p = _B.confirm);
            },
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final body = switch (_p) {
      _B.intro => MissionPresentation(
        lines: M.m4Lines,
        merge: false,
        button: M.m4Button,
        buttonColor: AppColors.magic,
        labelColor: AppColors.red,
        onLine: (i) => AudioService.instance.sfx(
          i == 0 ? Sfx.alert : Sfx.select,
          volume: 0.35,
        ),
        hero: const AnimatedRadar(found: false, size: 300),
        onButton: () {
          AudioService.instance.duck(0.3);
          _ducked = true;
          setState(() => _p = _B.spy);
        },
      ),
      _B.spy => _spy(context),
      _B.big => _big(context),
      _B.confirm => MissionConfirmation(
        lead: M.m4Lead,
        prompt: M.m4Prompt,
        scanMessage: M.m4Scan,
        scanDone: M.m4Done,
        color: AppColors.pink,
        onComplete: widget.onComplete,
      ),
    };
    return MissionScene(
      style: _p == _B.confirm ? BgStyle.finale : BgStyle.security,
      snow: _p == _B.confirm,
      tint: _p == _B.confirm ? null : const Color(0x66000010),
      child: body,
    );
  }
}
