import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/art/art.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/responsive.dart';
import '../../../core/widgets/animated_button.dart';
import '../../../core/widgets/animated_dialogue.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/effects.dart';
import '../../../core/widgets/scene_background.dart';
import '../../debug/dev_hooks.dart';
import '../config/family_missions_strings.dart';
import '../widgets/mission_avatar.dart';
import '../widgets/mission_confirmation.dart';
import '../widgets/mission_scene.dart';

enum _R { lines, big, vs, board, lost, tie, won, confirm }

/// Misión 5: duelo de cachipún contra el tío Marce. La app nunca juega:
/// solo lleva el marcador de las rondas.
class RpsMissionScreen extends StatefulWidget {
  const RpsMissionScreen({super.key, required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<RpsMissionScreen> createState() => _RpsMissionScreenState();
}

class _RpsMissionScreenState extends State<RpsMissionScreen> {
  _R _p = _R.lines;
  int _round = 1;
  bool _winReady = false;
  bool _bigReady = false;
  bool _locked = false; // evita doble pulsación de resultados
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    DevHooks.rpsWin.addListener(_debugWin);
  }

  @override
  void dispose() {
    DevHooks.rpsWin.removeListener(_debugWin);
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  void _debugWin() {
    if (_p == _R.board) _result(_R.won);
  }

  void _after(int ms, VoidCallback f) => _timers.add(
    Timer(DevConfig.dur(ms), () {
      if (mounted) f();
    }),
  );

  void _toBig() {
    final a = AudioService.instance;
    a.sfx(Sfx.heartbeat, volume: 0.9);
    setState(() => _p = _R.big);
    _after(700, () => a.sfx(Sfx.counter, volume: 0.8));
    _after(1800, () => setState(() => _bigReady = true));
  }

  void _result(_R r) {
    if (_locked) return;
    _locked = true;
    final a = AudioService.instance;
    switch (r) {
      case _R.lost:
        a.sfx(Sfx.incorrect);
      case _R.tie:
        a.sfx(Sfx.bounce);
      default:
        a.sfx(Sfx.victory);
        a.sfx(Sfx.confetti);
    }
    setState(() {
      _p = r;
      _winReady = false;
    });
  }

  void _nextRound() {
    setState(() {
      _round++;
      _locked = false;
      _p = _R.board;
    });
  }

  Widget _versus(BuildContext context) {
    final portrait = context.isPortrait;
    final a = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MissionAvatar(size: context.s(portrait ? 120 : 170), long: true),
        Text(
          M.m5Vs[0],
          style: AppText.title(context.s(30), color: AppColors.gold),
        ),
      ],
    );
    final b = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MissionAvatar(
          size: context.s(portrait ? 120 : 170),
          mustache: true,
          hair: const Color(0xFF2A2A2A),
          ring: AppColors.red,
        ),
        Text(
          M.m5Vs[2],
          style: AppText.title(context.s(30), color: AppColors.red),
        ),
      ],
    );
    final vs = BigPop(
      M.m5Vs[1],
      size: portrait ? 50 : 70,
      color: AppColors.warmWhite,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        a,
        SizedBox(width: context.s(24)),
        vs,
        SizedBox(width: context.s(24)),
        b,
      ],
    );
  }

  Widget _vsScreen(BuildContext context) => Column(
    children: [
      Expanded(
        flex: 4,
        child: Center(child: FittedBox(child: _versus(context))),
      ),
      Expanded(
        flex: 2,
        child: DelayedReveal(
          delay: const Duration(milliseconds: 900),
          child: Center(
            child: Text(
              M.m5Rule,
              textAlign: TextAlign.center,
              style: AppText.title(context.s(32), color: AppColors.warmWhite),
            ),
          ),
        ),
      ),
      SizedBox(
        height: context.s(110),
        child: DelayedReveal(
          delay: const Duration(milliseconds: 1700),
          child: BounceButton(
            label: M.m5Start,
            color: AppColors.red,
            fontSize: 32,
            minWidth: 380,
            onTap: () {
              if (_p != _R.vs) return;
              AudioService.instance.sfx(Sfx.whoosh);
              setState(() => _p = _R.board);
            },
          ),
        ),
      ),
    ],
  );

  Widget _board(BuildContext context) {
    final big = context.isPortrait ? 28.0 : 34.0;
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: BigPop(M.round(_round), key: ValueKey(_round), size: 64),
        ),
        Expanded(
          child: Center(child: FittedBox(child: _versus(context))),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: context.s(20),
          runSpacing: context.s(12),
          children: [
            BounceButton(
              label: M.won,
              color: AppColors.green,
              fontSize: big,
              minWidth: 260,
              height: 92,
              onTap: () => _result(_R.won),
            ),
            BounceButton(
              label: M.lost,
              color: AppColors.red,
              fontSize: big,
              minWidth: 260,
              height: 92,
              onTap: () => _result(_R.lost),
            ),
            BounceButton(
              label: M.tie,
              color: AppColors.deepBlue,
              fontSize: big,
              minWidth: 260,
              height: 92,
              onTap: () => _result(_R.tie),
            ),
          ],
        ),
        SizedBox(height: context.s(10)),
      ],
    );
  }

  Widget _lost(BuildContext context) => Column(
    children: [
      Expanded(
        child: _NarrateThen(
          lines: M.lostLines,
          button: M.another,
          color: AppColors.red,
          extra: M.revenge,
          onTap: _nextRound,
        ),
      ),
    ],
  );

  Widget _tie(BuildContext context) => Column(
    children: [
      Expanded(
        child: _NarrateThen(
          lines: M.tieLines,
          button: M.tieButton,
          color: AppColors.deepBlue,
          onTap: _nextRound,
        ),
      ),
    ],
  );

  Widget _won(BuildContext context) => Column(
    children: [
      Expanded(
        flex: 3,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ArtIcon(
                  Art.trophy,
                  size: context.s(context.isPortrait ? 140 : 190),
                ),
                BigPop(M.champion, size: 54),
              ],
            ),
          ),
        ),
      ),
      Expanded(
        flex: 3,
        child: Narrator(
          key: const ValueKey('rps-won'),
          lines: M.championLines,
          merge: false,
          size: 38,
          onDone: () => setState(() => _winReady = true),
        ),
      ),
      SizedBox(
        height: context.s(110),
        child: _winReady
            ? DelayedReveal(
                child: BounceButton(
                  label: '✅ ¡LISTO!',
                  color: AppColors.green,
                  fontSize: 30,
                  minWidth: 300,
                  onTap: () => setState(() => _p = _R.confirm),
                ),
              )
            : null,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final body = switch (_p) {
      _R.lines => Narrator(
        key: const ValueKey('rps-lines'),
        lines: M.m5Lines,
        merge: false,
        size: 40,
        holdAtEnd: true,
        onLine: (i) =>
            AudioService.instance.sfx(Sfx.heartbeat, volume: 0.5 + 0.1 * i),
        onDone: _toBig,
      ),
      _R.big => Column(
        children: [
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: BigPop(M.m5Big, size: 130),
              ),
            ),
          ),
          SizedBox(
            height: context.s(120),
            child: _bigReady
                ? DelayedReveal(
                    child: BounceButton(
                      label: M.m5Next,
                      color: AppColors.red,
                      fontSize: 32,
                      minWidth: 320,
                      onTap: () {
                        if (_p != _R.big) return;
                        AudioService.instance.sfx(Sfx.whoosh);
                        setState(() => _p = _R.vs);
                      },
                    ),
                  )
                : null,
          ),
        ],
      ),
      _R.vs => _vsScreen(context),
      _R.board => _board(context),
      _R.lost => _lost(context),
      _R.tie => _tie(context),
      _R.won => _won(context),
      _R.confirm => MissionConfirmation(
        prompt: M.m5Prompt,
        scanMessage: M.m5Scan,
        scanDone: M.m5Done,
        color: AppColors.gold,
        arts: const [Art.trophy, Art.star],
        onComplete: widget.onComplete,
      ),
    };
    return MissionScene(
      style: _p == _R.won || _p == _R.confirm ? BgStyle.finale : BgStyle.alert,
      snow: _p == _R.won || _p == _R.confirm,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_p == _R.won) const Confetti(),
          if (_p == _R.won) const FloatingArt(art: Art.star, count: 12),
          body,
        ],
      ),
    );
  }
}

/// Textos progresivos + (opcional) palabra grande + botón al terminar.
class _NarrateThen extends StatefulWidget {
  const _NarrateThen({
    required this.lines,
    required this.button,
    required this.color,
    required this.onTap,
    this.extra,
  });
  final List<String> lines;
  final String button;
  final Color color;
  final String? extra;
  final VoidCallback onTap;

  @override
  State<_NarrateThen> createState() => _NarrateThenState();
}

class _NarrateThenState extends State<_NarrateThen> {
  bool _ready = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: Narrator(
          key: ValueKey(widget.lines.first),
          lines: widget.lines,
          merge: false,
          size: 40,
          onDone: () => setState(() => _ready = true),
        ),
      ),
      if (_ready && widget.extra != null)
        FittedBox(
          fit: BoxFit.scaleDown,
          child: BigPop(widget.extra!, size: 70, color: AppColors.red),
        ),
      SizedBox(
        height: context.s(120),
        child: _ready
            ? DelayedReveal(
                child: BounceButton(
                  label: widget.button,
                  color: widget.color,
                  fontSize: 32,
                  minWidth: 340,
                  onTap: () {
                    if (_pressed) return;
                    _pressed = true;
                    widget.onTap();
                  },
                ),
              )
            : null,
      ),
    ],
  );
}
