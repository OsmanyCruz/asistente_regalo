import 'package:flutter/material.dart';

import '../../../core/art/art.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/responsive.dart';
import '../../../core/widgets/animated_button.dart';
import '../../../core/widgets/animated_dialogue.dart';
import '../../../core/widgets/effects.dart';
import '../../debug/dev_hooks.dart';
import '../config/family_missions_config.dart';
import '../config/family_missions_strings.dart';
import '../widgets/mission_bits.dart';
import '../widgets/mission_confirmation.dart';
import '../widgets/mission_countdown.dart';
import '../widgets/mission_presentation.dart';
import '../widgets/mission_scene.dart';

enum _H { intro, prepare, hugging, timeUp, confirm }

/// Misión 2: un abrazo de 10 segundos para la Lela, con temporizador grande.
class HugMissionScreen extends StatefulWidget {
  const HugMissionScreen({super.key, required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<HugMissionScreen> createState() => _HugMissionScreenState();
}

class _HugMissionScreenState extends State<HugMissionScreen>
    with SingleTickerProviderStateMixin {
  _H _p = _H.intro;
  late final MissionClock _clock = MissionClock(vsync: this, onTick: _onTick);
  int _left = MissionConfig.hugSeconds;
  double _progress = 0;
  bool _ready = false;
  bool _pressed = false;
  bool _musicLow = false;

  @override
  void initState() {
    super.initState();
    DevHooks.skipTimer.addListener(_skip);
  }

  @override
  void dispose() {
    DevHooks.skipTimer.removeListener(_skip);
    _clock.dispose();
    if (_musicLow) AudioService.instance.duck(1);
    super.dispose();
  }

  void _skip() {
    if (_p == _H.hugging) _clock.skip(MissionConfig.hugSeconds.toDouble());
  }

  void _start() {
    AudioService.instance.duck(0.5);
    _musicLow = true;
    setState(() {
      _p = _H.prepare;
      _left = MissionConfig.hugSeconds;
      _progress = 0;
    });
  }

  void _begin() {
    AudioService.instance.duck(0.5);
    _musicLow = true;
    _clock.start();
    setState(() {
      _left = MissionConfig.hugSeconds;
      _progress = 0;
      _p = _H.hugging;
    });
  }

  void _onTick(double s) {
    if (_p != _H.hugging) return;
    final total = MissionConfig.hugSeconds;
    final left = (total - s).ceil().clamp(0, total);
    if (left != _left) {
      AudioService.instance.sfx(Sfx.select, volume: 0.35);
    }
    if (s >= total) {
      _clock.stop();
      final a = AudioService.instance;
      a.sfx(Sfx.victory, volume: 0.9);
      a.sfx(Sfx.confetti);
      a.duck(1);
      _musicLow = false;
      setState(() {
        _left = 0;
        _progress = 1;
        _p = _H.timeUp;
        _ready = false;
      });
      return;
    }
    setState(() {
      _left = left;
      _progress = s / total;
    });
  }

  Widget _hugging(BuildContext context) => Column(
    children: [
      Expanded(
        child: Row(
          children: [
            Expanded(
              child: Center(
                child: FittedBox(
                  child: PulseScale(
                    amount: 0.16,
                    ms: 650,
                    child: ArtIcon(Art.heart, size: 330),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: FittedBox(child: BigNumber(_left, size: 300)),
              ),
            ),
          ],
        ),
      ),
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LinearProgressIndicator(
          value: _progress,
          minHeight: context.s(26),
          backgroundColor: Colors.black38,
          color: AppColors.pink,
        ),
      ),
      SizedBox(height: context.s(10)),
    ],
  );

  Widget _timeUp(BuildContext context) => Column(
    children: [
      Expanded(
        child: Narrator(
          key: const ValueKey('hug-up'),
          lines: M.m2TimeUp,
          size: 40,
          onDone: () => setState(() => _ready = true),
        ),
      ),
      SizedBox(
        height: context.s(120),
        child: _ready
            ? DelayedReveal(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: context.s(24),
                  runSpacing: context.s(10),
                  children: [
                    BounceButton(
                      label: M.m2Next,
                      color: AppColors.green,
                      fontSize: 30,
                      minWidth: 320,
                      onTap: () {
                        if (_pressed) return;
                        _pressed = true;
                        setState(() => _p = _H.confirm);
                      },
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _pressed = false;
                        _p = _H.prepare;
                      }),
                      child: Text(
                        M.m2Again,
                        style: AppText.title(
                          context.s(22),
                          color: AppColors.warmWhite,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : null,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final body = switch (_p) {
      _H.intro => MissionPresentation(
        label: M.m2Label,
        title: M.m2Title,
        lines: M.m2Lines,
        button: M.m2Button,
        buttonColor: AppColors.pink,
        hero: PulseScale(
          amount: 0.12,
          ms: 900,
          child: ArtIcon(Art.heart, size: 300),
        ),
        onButton: _start,
      ),
      _H.prepare => MissionCountdown(
        key: UniqueKey(),
        steps: const ['3', '2', '1', M.m2Go],
        color: AppColors.pink,
        onDone: _begin,
      ),
      _H.hugging => _hugging(context),
      _H.timeUp => _timeUp(context),
      _H.confirm => MissionConfirmation(
        prompt: M.m2Prompt,
        scanMessage: M.m2Scan,
        scanDone: M.m2Done,
        color: AppColors.pink,
        onComplete: widget.onComplete,
      ),
    };
    return MissionScene(
      tint: _p == _H.hugging || _p == _H.prepare
          ? const Color(0x33FF8A3C)
          : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_p == _H.hugging || _p == _H.timeUp)
            const FloatingArt(art: Art.heart, count: 14),
          if (_p == _H.timeUp) const Confetti(),
          body,
        ],
      ),
    );
  }
}
