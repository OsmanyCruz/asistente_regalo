import 'dart:async';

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
import '../../../core/widgets/scene_background.dart';
import '../../debug/dev_hooks.dart';
import '../config/family_missions_config.dart';
import '../config/family_missions_strings.dart';
import '../widgets/dance_floor.dart';
import '../widgets/mission_bits.dart';
import '../widgets/mission_confirmation.dart';
import '../widgets/mission_countdown.dart';
import '../widgets/mission_presentation.dart';
import '../widgets/mission_scene.dart';

enum _D { intro, prepare, dancing, applause, confirm }

/// Misión 3: baile de 20 s con la tía Javi. La pista es un archivo local
/// sustituible; si falta se usa otra pista del juego y nunca da error.
class DanceMissionScreen extends StatefulWidget {
  const DanceMissionScreen({super.key, required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<DanceMissionScreen> createState() => _DanceMissionScreenState();
}

class _DanceMissionScreenState extends State<DanceMissionScreen>
    with SingleTickerProviderStateMixin {
  _D _p = _D.intro;
  late final MissionClock _clock = MissionClock(vsync: this, onTick: _onTick);
  double _t = 0;
  int _left = MissionConfig.danceSeconds;
  bool _ready = false;
  bool _pressed = false;
  bool _musicChanged = false;

  @override
  void initState() {
    super.initState();
    DevHooks.skipTimer.addListener(_skip);
  }

  @override
  void dispose() {
    DevHooks.skipTimer.removeListener(_skip);
    _clock.dispose();
    if (_musicChanged) _restoreMusic(fade: 200);
    super.dispose();
  }

  void _skip() {
    if (_p == _D.dancing) _clock.skip(MissionConfig.danceSeconds.toDouble());
  }

  void _restoreMusic({int fade = 700}) {
    _musicChanged = false;
    final a = AudioService.instance;
    unawaited(
      a
          .stopMusic(fadeMs: fade)
          .then((_) => a.playMusic(MissionConfig.missionMusic)),
    );
  }

  /// Carga la canción en pausa durante la intro/cuenta atrás para que suene
  /// en cuanto aparece «¡A BAILAR!».
  Future<void> _preloadMusic() async {
    final a = AudioService.instance;
    _musicChanged = true;
    final track = await a.resolveDanceTrack();
    if (!mounted || !_musicChanged) return;
    await a.preloadMusic(
      track,
      startAtSec: track == Music.kpop ? MissionConfig.danceStartSecond : 0,
    );
  }

  void _prepare() {
    AudioService.instance.sfx(Sfx.whoosh);
    unawaited(_preloadMusic());
    setState(() {
      _p = _D.prepare;
      _pressed = false;
    });
  }

  void _begin() {
    unawaited(AudioService.instance.startPreloaded());
    _clock.start();
    setState(() {
      _t = 0;
      _left = MissionConfig.danceSeconds;
      _p = _D.dancing;
    });
  }

  void _onTick(double s) {
    if (_p != _D.dancing) return;
    final total = MissionConfig.danceSeconds;
    if (s >= total) {
      _clock.stop();
      final a = AudioService.instance;
      // vuelve la música tranquila y suena el aplauso
      _restoreMusic();
      a.sfx(Sfx.victory);
      a.sfx(Sfx.confetti);
      setState(() {
        _p = _D.applause;
        _ready = false;
      });
      return;
    }
    setState(() {
      _t = s;
      _left = (total - s).ceil().clamp(0, total);
    });
  }

  Widget _dancing(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Column(
        children: [
          Expanded(
            child: Center(
              child: FittedBox(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PulseScale(
                      amount: 0.12,
                      ms: 480,
                      child: ArtIcon(Art.star, size: 200),
                    ),
                    const SizedBox(width: 40),
                    BigNumber(_left, size: 300, color: Colors.white),
                    const SizedBox(width: 40),
                    PulseScale(
                      amount: 0.12,
                      ms: 480,
                      child: ArtIcon(Art.star, size: 200),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: (_t / MissionConfig.danceSeconds).clamp(0.0, 1.0),
              minHeight: context.s(22),
              backgroundColor: Colors.black38,
              color: const Color(0xFFFF4FA3),
            ),
          ),
          SizedBox(height: context.s(10)),
        ],
      ),
    ],
  );

  Widget _applause(BuildContext context) => Column(
    children: [
      Expanded(
        child: Narrator(
          key: const ValueKey('dance-applause'),
          lines: M.m3Applause,
          size: 40,
          onDone: () => setState(() => _ready = true),
        ),
      ),
      if (_ready) ...[
        const DelayedReveal(child: BandPoster(text: M.m3Band, size: 60)),
        SizedBox(height: context.s(14)),
        DelayedReveal(
          delay: const Duration(milliseconds: 700),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: context.s(24),
            children: [
              BounceButton(
                label: M.m3Next,
                color: AppColors.green,
                fontSize: 30,
                minWidth: 320,
                onTap: () {
                  if (_pressed) return;
                  _pressed = true;
                  setState(() => _p = _D.confirm);
                },
              ),
              TextButton(
                onPressed: _prepare,
                child: Text(
                  M.m3Again,
                  style: AppText.title(
                    context.s(22),
                    color: AppColors.warmWhite,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: context.s(8)),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    final party = _p == _D.dancing || _p == _D.prepare;
    final body = switch (_p) {
      _D.intro => MissionPresentation(
        label: M.m3Label,
        title: M.m3Title,
        lines: M.m3Lines,
        button: M.m3Button,
        buttonColor: const Color(0xFFFF4FA3),
        hero: PulseScale(
          amount: 0.1,
          ms: 700,
          child: SizedBox(
            width: 280,
            height: 280,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ArtIcon(Art.star, size: 250),
                const Positioned(
                  top: 0,
                  right: 10,
                  child: Text('🎶', style: TextStyle(fontSize: 70)),
                ),
              ],
            ),
          ),
        ),
        onButton: _prepare,
      ),
      _D.prepare => MissionCountdown(
        key: UniqueKey(),
        steps: const ['3', '2', '1', M.m3Go],
        color: const Color(0xFFFF4FA3),
        onDone: _begin,
      ),
      _D.dancing => _dancing(context),
      _D.applause => _applause(context),
      _D.confirm => MissionConfirmation(
        prompt: M.m3Prompt,
        scanMessage: M.m3Scan,
        scanDone: M.m3Done,
        analysis: const [],
        color: AppColors.magic,
        arts: const [Art.star, Art.heart],
        onComplete: widget.onComplete,
      ),
    };
    return MissionScene(
      style: party ? BgStyle.magic : BgStyle.finale,
      snow: !party,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_p == _D.dancing) Positioned.fill(child: DanceFloor(t: _t)),
          if (_p == _D.applause) const Confetti(),
          body,
        ],
      ),
    );
  }
}
