import 'dart:async';
import 'dart:math' as math;

import '../family_missions/widgets/mission_continue.dart';

import 'package:flutter/material.dart';

import '../../core/art/art.dart';
import '../../core/constants/app_assets.dart';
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

enum _C { suspicion, idea, hint, games, dare }

/// Transición CAPTCHA → videojuego: la app sospecha que quien juega es mamá
/// y propone un reto de videojuegos para comprobarlo.
class ChallengeScreen extends StatefulWidget {
  const ChallengeScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends State<ChallengeScreen> {
  _C _phase = _C.suspicion;
  bool _funny = false;
  bool _thinkingLine = false;
  final List<Timer> _timers = [];
  late final int _funnyIndex = Narrator.mergeLines(S.challengeSuspicion)
      .indexWhere((l) => l.contains(S.challengeFunnyWord));

  @override
  void initState() {
    super.initState();
    final p = DevHooks.challengePhase;
    DevHooks.challengePhase = null;
    if (p != null) {
      for (final v in _C.values) {
        if (v.name == p) _phase = v;
      }
    }
    AudioService.instance.sfxBlocked = false;
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  void _go(_C p) {
    if (mounted) setState(() => _phase = p);
  }

  void _onLine(int i) {
    final lines = Narrator.mergeLines(S.challengeSuspicion);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _funny = i == _funnyIndex;
        _thinkingLine = i == lines.length - 1;
      });
      if (_funny) AudioService.instance.sfx(Sfx.bounce, volume: 0.8);
    });
  }

  void _enterIdea() {
    final a = AudioService.instance;
    a.sfx(Sfx.magic);
    _go(_C.idea);
  }

  void _enterGames() {
    final a = AudioService.instance;
    a.sfx(Sfx.victory, volume: 0.7);
    a.sfx(Sfx.collect);
    _go(_C.games);
  }

  Widget _suspicion(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (_funny) const FloatingArt(art: Art.heart, count: 12),
      if (_thinkingLine) const _Question(),
      Column(
        children: [
          Expanded(
            flex: 4,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _funny
                    ? _Pop(
                        key: const ValueKey('f'),
                        child: Text(
                          '😎',
                          style: TextStyle(fontSize: context.s(120)),
                        ),
                      )
                    : const SizedBox.shrink(key: ValueKey('n')),
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Narrator(
              key: const ValueKey('ch-sus'),
              lines: S.challengeSuspicion,
              size: 38,
              extraHold: const {0: 1000},
              onLine: _onLine,
              holdAtEnd: true,
              onDone: _enterIdea,
            ),
          ),
        ],
      ),
    ],
  );

  Widget _idea(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const SunRays(),
      Align(
        alignment: Alignment.bottomCenter,
        child: ContinueButton(delayMs: 1800, onTap: () => _go(_C.hint)),
      ),
      Center(
        child: _Pop(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('💡', style: TextStyle(fontSize: context.s(150))),
              const BigPop('¡YA SÉ!', size: 80),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _hint(BuildContext context) => Narrator(
    key: const ValueKey('ch-hint'),
    lines: S.challengeHint,
    size: 40,
    holdAtEnd: true,
    onDone: _enterGames,
  );

  Widget _games(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const Confetti(),
      const FloatingArt(art: Art.star, count: 14),
      Align(
        alignment: Alignment.bottomCenter,
        child: ContinueButton(delayMs: 1800, onTap: () => _go(_C.dare)),
      ),
      Center(
        child: _Pop(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: context.s(10)),
            child: BigPop(S.challengeGames, size: 76, color: AppColors.green),
          ),
        ),
      ),
    ],
  );

  bool _dareReady = false;
  Widget _dare(BuildContext context) => Column(
    children: [
      Expanded(
        child: Narrator(
          key: const ValueKey('ch-dare'),
          lines: S.challengeDare,
          size: 38,
          onDone: () => setState(() => _dareReady = true),
        ),
      ),
      SizedBox(
        height: context.s(120),
        child: _dareReady
            ? DelayedReveal(
                child: BounceButton(
                  label: S.challengeEasy,
                  color: AppColors.green,
                  fontSize: 32,
                  minWidth: 340,
                  onTap: () =>
                      widget.controller.advance(AdventureStage.gameChallenge),
                ),
              )
            : null,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final body = switch (_phase) {
      _C.suspicion => _suspicion(context),
      _C.idea => _idea(context),
      _C.hint => _hint(context),
      _C.games => _games(context),
      _C.dare => _dare(context),
    };
    return SceneBackground(
      style: BgStyle.magic,
      snow: false,
      child: SafeArea(
        child: Padding(padding: EdgeInsets.all(context.s(30)), child: body),
      ),
    );
  }
}

class _Pop extends StatelessWidget {
  const _Pop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 900),
    curve: Curves.elasticOut,
    builder: (_, v, c) => Transform.rotate(
      angle: (1 - v) * 0.5,
      child: Transform.scale(scale: v.clamp(0.0, 1.4), child: c),
    ),
    child: child,
  );
}

/// Signos de interrogación flotando mientras la app «piensa».
class _Question extends StatefulWidget {
  const _Question();

  @override
  State<_Question> createState() => _QuestionState();
}

class _QuestionState extends State<_Question>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, _) => LayoutBuilder(
        builder: (_, box) => Stack(
          children: [
            for (var i = 0; i < 8; i++)
              Builder(
                builder: (_) {
                  final f = (_c.value + i / 8) % 1.0;
                  return Positioned(
                    left:
                        box.maxWidth * (0.08 + 0.84 * ((i * 0.37) % 1.0)) +
                        math.sin(f * 6 + i) * 12,
                    top: box.maxHeight * (0.55 - 0.5 * f),
                    child: Opacity(
                      opacity: math.sin(f * math.pi).clamp(0.0, 1.0) * 0.8,
                      child: Text(
                        i.isEven ? '❓' : '❔',
                        style: TextStyle(fontSize: 26 + (i % 3) * 10),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    ),
  );
}
