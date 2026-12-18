import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/art/art.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_config.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/responsive.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/widgets/animated_dialogue.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/effects.dart';
import '../../core/widgets/scene_background.dart';
import '../adventure/adventure_controller.dart';
import 'animated_radar.dart';

/// Desenlace: radar, pistas de Santa, mensaje emotivo y pantalla final.
class FinaleScreen extends StatelessWidget {
  const FinaleScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(duration: DevConfig.dur(600), child: _page());
  }

  Widget _page() {
    final stage = controller.stage;
    switch (stage) {
      case AdventureStage.santaClues:
        return _SantaClues(
          key: const ValueKey('clues'),
          controller: controller,
        );
      case AdventureStage.emotionalMessage:
        return _Emotional(key: const ValueKey('emo'), controller: controller);
      case AdventureStage.christmasEnding:
        return const ChristmasEnding(key: ValueKey('end'));
      default:
        return _GiftLocation(
          key: const ValueKey('loc'),
          controller: controller,
        );
    }
  }
}

// ------------------------------------------------------------ localización

class _GiftLocation extends StatefulWidget {
  const _GiftLocation({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<_GiftLocation> createState() => _GiftLocationState();
}

class _GiftLocationState extends State<_GiftLocation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _p = AnimationController(
    vsync: this,
    duration: DevConfig.dur(9000),
  );
  Timer? _ping;
  Timer? _next;
  int _msg = -1;
  bool _found = false;

  @override
  void initState() {
    super.initState();
    _p.addListener(() {
      final m = (_p.value * 3).floor().clamp(0, 2);
      if (m != _msg) setState(() => _msg = m);
    });
    _p.forward().whenComplete(_complete);
    _ping = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (!_found && !AppPause.paused) {
        AudioService.instance.sfx(Sfx.radar, volume: 0.6);
      }
    });
    AudioService.instance.sfx(Sfx.radar, volume: 0.6);
  }

  void _complete() {
    if (!mounted) return;
    AudioService.instance.sfx(Sfx.correct);
    AudioService.instance.sfx(Sfx.magic, volume: 0.7);
    setState(() => _found = true);
    _next = Timer(DevConfig.dur(2200), () {
      if (mounted) widget.controller.advance(AdventureStage.giftLocation);
    });
  }

  @override
  void dispose() {
    _ping?.cancel();
    _next?.cancel();
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _found ? S.located : (_msg < 0 ? S.radar[0] : S.radar[_msg]);
    return SceneBackground(
      style: BgStyle.scanner,
      lights: true,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(context.s(40)),
          child: AdaptiveSplit(
            flex: const [5, 5],
            portraitFlex: const [5, 4],
            gap: context.s(30),
            first: Center(
              child: FittedBox(child: AnimatedRadar(found: _found, size: 420)),
            ),
            second: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GlassPanel(
                  color: _found ? AppColors.gold : AppColors.night,
                  child: SizedBox(
                    height: context.s(120),
                    width: double.infinity,
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (c, a) => ScaleTransition(
                          scale: a,
                          child: FadeTransition(opacity: a, child: c),
                        ),
                        child: FittedBox(
                          key: ValueKey(text),
                          fit: BoxFit.scaleDown,
                          child: Text(
                            text,
                            textAlign: TextAlign.center,
                            style: AppText.title(
                              context.s(38),
                              color: _found
                                  ? AppColors.gold
                                  : AppColors.warmWhite,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: context.s(24)),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedBuilder(
                    animation: _p,
                    builder: (_, _) => Stack(
                      children: [
                        Container(
                          height: context.s(26),
                          color: Colors.black.withValues(alpha: 0.4),
                        ),
                        FractionallySizedBox(
                          widthFactor: _p.value.clamp(0.02, 1),
                          child: Container(
                            height: context.s(26),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.green, AppColors.gold],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: context.s(14)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: context.s(8)),
                        child: Icon(
                          _msg >= i || _found
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: AppColors.green,
                          size: context.s(30),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ pistas

class _SantaClues extends StatefulWidget {
  const _SantaClues({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<_SantaClues> createState() => _SantaCluesState();
}

class _SantaCluesState extends State<_SantaClues> {
  bool _done = false;
  int _line = 0;
  String? _wrong;

  @override
  Widget build(BuildContext context) {
    final lines = [...S.clueIntro, ...S.clues];
    final isClue = _line >= S.clueIntro.length;
    return SceneBackground(
      style: BgStyle.finale,
      lights: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const SunRays(),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.all(context.s(40)),
              child: AdaptiveSplit(
                flex: const [3, 7],
                portraitFlex: const [2, 8],
                gap: 0,
                first: Center(
                  child: FittedBox(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: isClue ? 1 : 0.0),
                      duration: const Duration(milliseconds: 500),
                      builder: (_, v, _) => Transform.rotate(
                        angle: -0.15 + v * 0.1,
                        child: ArtIcon(Art.santaHat, size: 260),
                      ),
                    ),
                  ),
                ),
                second: Column(
                  children: [
                    Expanded(
                      child: Narrator(
                        key: const ValueKey('clue-lines'),
                        merge: false,
                        lines: lines,
                        size: 38,
                        extraHold: const {5: 1500, 6: 700},
                        onLine: (i) {
                          AudioService.instance.sfx(
                            i >= S.clueIntro.length ? Sfx.magic : Sfx.select,
                            volume: 0.6,
                          );
                          if (mounted) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) setState(() => _line = i);
                            });
                          }
                        },
                        onDone: () => setState(() => _done = true),
                      ),
                    ),
                    SizedBox(
                      height: context.s(_wrong == null ? 190 : 250),
                      child: _done
                          ? DelayedReveal(
                              child: Column(
                                children: [
                                  if (_wrong != null)
                                    Padding(
                                      padding: EdgeInsets.only(
                                        bottom: context.s(10),
                                      ),
                                      child: Text(
                                        _wrong!,
                                        textAlign: TextAlign.center,
                                        style: AppText.title(
                                          context.s(26),
                                          color: AppColors.gold,
                                        ),
                                      ),
                                    ),
                                  SizedBox(
                                    width: double.infinity,
                                    child: BounceButton(
                                      label: S.guessMom,
                                      color: AppColors.magic,
                                      fontSize: 28,
                                      height: 72,
                                      onTap: () => setState(
                                        () => _wrong = S.guessMomWrong,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: context.s(14)),
                                  SizedBox(
                                    width: double.infinity,
                                    child: BounceButton(
                                      label: S.guessOsmany,
                                      color: AppColors.green,
                                      fontSize: 28,
                                      height: 72,
                                      onTap: () => widget.controller.advance(
                                        AdventureStage.santaClues,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ mensaje emotivo

class _Emotional extends StatefulWidget {
  const _Emotional({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<_Emotional> createState() => _EmotionalState();
}

class _EmotionalState extends State<_Emotional> {
  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SceneBackground(
    style: BgStyle.finale,
    lights: true,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const FloatingArt(art: Art.star, count: 16),
        const FloatingArt(art: Art.heart, count: 7),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.all(context.s(50)),
            child: Narrator(
              key: const ValueKey('emo-lines'),
              lines: S.emotional,
              size: 40,
              bold: true,
              extraHold: const {0: 1200, 1: 1500},
              onDone: () {
                // Tiempo suficiente para leer el mensaje completo.
                _t = Timer(DevConfig.dur(5500), () {
                  if (mounted) {
                    widget.controller.advance(AdventureStage.emotionalMessage);
                  }
                });
              },
            ),
          ),
        ),
      ],
    ),
  );
}

// ------------------------------------------------------------ final

class ChristmasEnding extends StatefulWidget {
  const ChristmasEnding({super.key});

  @override
  State<ChristmasEnding> createState() => _ChristmasEndingState();
}

class _ChristmasEndingState extends State<ChristmasEnding> {
  bool _question = false;
  bool _celebrate = false;
  final List<Timer> _timers = [];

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

  void _showQuestion() => setState(() {
    _question = true;
    AudioService.instance.sfx(Sfx.bounce);
    AudioService.instance.sfx(Sfx.heartbeat, volume: 0.7);
    _after(2600, () {
      AudioService.instance.sfx(Sfx.victory, volume: 0.8);
      AudioService.instance.sfx(Sfx.confetti);
      AudioService.instance.sfx(Sfx.jingle);
      setState(() => _celebrate = true);
    });
  });

  @override
  Widget build(BuildContext context) => SceneBackground(
    style: BgStyle.finale,
    lights: true,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const SunRays(),
        const FloatingArt(art: Art.star, count: 18),
        if (_celebrate) const Confetti(burst: false, count: 110),
        Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: EdgeInsets.all(context.s(12)),
            child: ArtIcon(
              Art.tree,
              size: context.s(context.isPortrait ? 120 : 210),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: EdgeInsets.all(context.s(12)),
            child: ArtIcon(
              Art.tree,
              size: context.s(context.isPortrait ? 120 : 210),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.isPortrait ? context.s(28) : context.s(120),
              vertical: context.s(30),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!_question)
                  Expanded(
                    child: Narrator(
                      key: const ValueKey('end-lines'),
                      lines: S.ending1,
                      size: 42,
                      bold: true,
                      merge: false,
                      holdAtEnd: true,
                      onDone: () => _after(300, _showQuestion),
                    ),
                  )
                else
                  // Los tres textos juntos y en el centro, donde miran los ojos.
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedOpacity(
                            duration: const Duration(milliseconds: 400),
                            opacity: _celebrate ? 1 : 0,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: BigPop(
                                S.merryChristmas,
                                key: const ValueKey('merry'),
                                size: 54,
                              ),
                            ),
                          ),
                          SizedBox(height: context.s(14)),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: BigPop(
                              S.endingQuestion,
                              size: 90,
                              color: AppColors.warmWhite,
                            ),
                          ),
                          SizedBox(height: context.s(14)),
                          AnimatedOpacity(
                            duration: const Duration(milliseconds: 400),
                            opacity: _celebrate ? 1 : 0,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: BigPop(
                                S.endingGift,
                                key: const ValueKey('gift'),
                                size: 60,
                                color: AppColors.gold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
