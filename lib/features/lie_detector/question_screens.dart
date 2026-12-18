import 'dart:math' as math;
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
import 'mom_counter.dart';

const _optColors = [
  AppColors.pink,
  AppColors.magic,
  AppColors.green,
  AppColors.red,
];

/// Cuadrícula 2x2 de opciones de texto.
class OptionGrid extends StatelessWidget {
  const OptionGrid({super.key, required this.options, required this.onPick});
  final List<String> options;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final gap = context.s(18);
    Widget cell(int i) => Expanded(
      child: BounceButton(
        label: options[i],
        color: _optColors[i % _optColors.length],
        fontSize: 27,
        height: 84,
        onTap: () => onPick(i),
      ),
    );
    if (context.isPortrait) {
      // Móvil en vertical: una columna de botones anchos.
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) SizedBox(height: gap * 0.8),
            SizedBox(
              width: double.infinity,
              child: BounceButton(
                label: options[i],
                color: _optColors[i % _optColors.length],
                fontSize: 26,
                height: 76,
                onTap: () => onPick(i),
              ),
            ),
          ],
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, box) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              cell(0),
              SizedBox(width: gap),
              cell(1),
            ],
          ),
          SizedBox(height: gap),
          Row(
            children: [
              cell(2),
              SizedBox(width: gap),
              cell(3),
            ],
          ),
        ],
      ),
    );
  }
}

/// Base de una pregunta: pregunta arriba (narrador) y contenido abajo.
class _QuestionFrame extends StatelessWidget {
  const _QuestionFrame({
    required this.top,
    required this.bottom,
    this.topFlex = 4,
    this.bottomFlex = 5,
  });
  final Widget top;
  final Widget bottom;
  final int topFlex;
  final int bottomFlex;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        context.isPortrait ? context.s(24) : context.s(60),
        context.isPortrait ? context.s(44) : context.s(56),
        context.isPortrait ? context.s(24) : context.s(60),
        context.s(30),
      ),
      child: Column(
        children: [
          Expanded(flex: topFlex, child: top),
          SizedBox(height: context.s(12)),
          Expanded(flex: bottomFlex, child: bottom),
        ],
      ),
    ),
  );
}

// ============================================================== PREGUNTA 1

enum _MomPhase { ask, counting, flooding, end }

class MomQuestionScreen extends StatefulWidget {
  const MomQuestionScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<MomQuestionScreen> createState() => _MomQuestionScreenState();
}

class _MomQuestionScreenState extends State<MomQuestionScreen>
    with SingleTickerProviderStateMixin {
  _MomPhase _phase = _MomPhase.ask;
  bool _stillShown = false;
  bool _endDone = false;
  bool _exiting = false;
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: DevConfig.dur(900),
  );
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _exit.dispose();
    super.dispose();
  }

  void _pick(int _) {
    if (_phase != _MomPhase.ask) return;
    setState(() => _phase = _MomPhase.counting);
  }

  void _counted() {
    AudioService.instance.sfx(Sfx.alert, volume: 0.5);
    setState(() {
      _stillShown = true;
      _phase = _MomPhase.flooding;
    });
    _timer = Timer(DevConfig.dur(4800), () {
      if (mounted) setState(() => _phase = _MomPhase.end);
    });
  }

  void _continue() {
    if (_exiting) return;
    _exiting = true;
    AudioService.instance.sfx(Sfx.whoosh);
    _exit.forward().whenComplete(() {
      if (mounted) widget.controller.advance(AdventureStage.momQuestion);
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return SceneBackground(
      style: BgStyle.scanner,
      snow: false,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_stillShown) MomWordsFlood(exit: _exit),
          switch (_phase) {
            _MomPhase.ask => _QuestionFrame(
              top: Narrator(
                key: const ValueKey('q1'),
                lines: const [S.q1],
                size: 38,
              ),
              bottom: DelayedReveal(
                child: OptionGrid(options: S.q1Options, onPick: _pick),
              ),
            ),
            _MomPhase.counting => SafeArea(
              child: Center(child: MomCounter(onDone: _counted)),
            ),
            _ => SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_phase == _MomPhase.flooding)
                    GlassPanel(
                      color: AppColors.red,
                      child: Text(
                        S.q1Still,
                        style: AppText.title(
                          context.s(46),
                          color: AppColors.gold,
                        ),
                      ),
                    )
                  else ...[
                    SizedBox(
                      height: context.s(230),
                      child: Narrator(
                        key: const ValueKey('q1end'),
                        lines: S.q1End,
                        size: 34,
                        onDone: () => setState(() => _endDone = true),
                      ),
                    ),
                    SizedBox(
                      height: context.s(110),
                      child: _endDone && !_exiting
                          ? DelayedReveal(
                              child: BounceButton(
                                label: S.next,
                                color: AppColors.green,
                                fontSize: 32,
                                minWidth: 280,
                                onTap: _continue,
                              ),
                            )
                          : null,
                    ),
                  ],
                ],
              ),
            ),
          },
        ],
      ),
    );
  }
}

// ============================================================== PREGUNTA 2

enum _ShowerPhase {
  ask,
  lie,
  calling,
  lieEnd,
  soon,
  soonClock,
  soonEnd,
  game,
  deaf,
  deafBang,
  deafEnd,
}

class ShowerQuestionScreen extends StatefulWidget {
  const ShowerQuestionScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<ShowerQuestionScreen> createState() => _ShowerQuestionScreenState();
}

class _ShowerQuestionScreenState extends State<ShowerQuestionScreen>
    with TickerProviderStateMixin {
  _ShowerPhase _phase = _ShowerPhase.ask;
  int _lieCount = 0;
  bool _ready = false; // botones finales
  final List<Timer> _timers = [];
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: DevConfig.dur(3600),
  );
  int _clockMsg = -1;

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _clock.dispose();
    super.dispose();
  }

  void _after(int ms, VoidCallback f) => _timers.add(
    Timer(DevConfig.dur(ms), () {
      if (mounted) f();
    }),
  );

  void _go(_ShowerPhase p) => setState(() {
    _phase = p;
    _ready = false;
  });

  void _pick(int i) {
    if (_phase != _ShowerPhase.ask) return;
    switch (i) {
      case 0:
        _lieCount++;
        AudioService.instance.sfx(Sfx.alert, volume: 0.7);
        _go(_ShowerPhase.lie);
      case 1:
        AudioService.instance.sfx(Sfx.correct);
        _go(_ShowerPhase.soon);
      case 2:
        AudioService.instance.sfx(Sfx.correct);
        _go(_ShowerPhase.game);
      default:
        AudioService.instance.sfx(Sfx.correct);
        _go(_ShowerPhase.deaf);
    }
  }

  void _lineDone() {
    switch (_phase) {
      case _ShowerPhase.lie:
        _go(_ShowerPhase.calling);
        AudioService.instance.sfx(Sfx.phone);
        _after(2200, () => _go(_ShowerPhase.lieEnd));
      case _ShowerPhase.soon:
        _go(_ShowerPhase.soonClock);
        AudioService.instance.sfx(Sfx.countdown, volume: 0.6);
        _clock.forward(from: 0);
        _after(600, () => setState(() => _clockMsg = 0));
        _after(1700, () => setState(() => _clockMsg = 1));
        _after(2800, () => setState(() => _clockMsg = 2));
        _after(4300, () => _go(_ShowerPhase.soonEnd));
      case _ShowerPhase.deaf:
        _after(700, () {
          AudioService.instance.sfx(Sfx.alert, volume: 0.5);
          AudioService.instance.sfx(Sfx.bounce);
          _go(_ShowerPhase.deafBang);
        });
        _after(3400, () => _go(_ShowerPhase.deafEnd));
      case _ShowerPhase.lieEnd ||
          _ShowerPhase.soonEnd ||
          _ShowerPhase.game ||
          _ShowerPhase.deafEnd:
        setState(() => _ready = true);
      default:
        break;
    }
  }

  void _continue() => widget.controller.advance(AdventureStage.showerQuestion);

  List<String> get _lines => switch (_phase) {
    _ShowerPhase.lie => S.q2Lie,
    _ShowerPhase.calling => const [S.callingMom],
    _ShowerPhase.lieEnd => const [S.q2LieEnd],
    _ShowerPhase.soon => S.q2Soon,
    _ShowerPhase.soonEnd => const [S.q2SoonEnd],
    _ShowerPhase.game => S.q2Game,
    _ShowerPhase.deaf => S.q2Deaf,
    _ShowerPhase.deafEnd => const [S.q2DeafEnd],
    _ => const [],
  };

  Widget _bottom(BuildContext context) {
    switch (_phase) {
      case _ShowerPhase.ask:
        return DelayedReveal(
          child: OptionGrid(options: S.q2Options, onPick: _pick),
        );
      case _ShowerPhase.calling:
        return const Center(child: PhoneRinging(size: 160));
      case _ShowerPhase.soonClock:
        return _clockView(context);
      case _ShowerPhase.deafBang:
        return Center(
          child: Flex(
            direction: context.isPortrait ? Axis.vertical : Axis.horizontal,
            mainAxisSize: MainAxisSize.min,
            children: [
              const BigPop(S.nutellaKitchen, size: 64),
              SizedBox(width: context.s(24), height: context.s(12)),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1000),
                curve: Curves.elasticOut,
                builder: (_, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: ArtIcon(Art.nutella, size: context.s(200)),
              ),
            ],
          ),
        );
      default:
        return _buttons(context);
    }
  }

  Widget _buttons(BuildContext context) {
    if (!_ready) return const SizedBox.shrink();
    final lie = _phase == _ShowerPhase.lieEnd;
    return DelayedReveal(
      child: Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: context.s(24),
          runSpacing: context.s(16),
          children: [
            if (lie)
              BounceButton(
                label: S.retry,
                color: AppColors.red,
                onTap: () => _go(_ShowerPhase.ask),
              ),
            if (!lie || _lieCount >= AppConfig.showerLieSkipAfter)
              BounceButton(
                label: S.next,
                color: AppColors.green,
                minWidth: 260,
                onTap: _continue,
              ),
          ],
        ),
      ),
    );
  }

  Widget _clockView(BuildContext context) => Flex(
    direction: context.isPortrait ? Axis.vertical : Axis.horizontal,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      AnimatedBuilder(
        animation: _clock,
        builder: (_, _) => ArtIcon(
          Art.clock,
          size: context.s(230),
          t: Curves.easeIn.transform(_clock.value) * 14,
        ),
      ),
      SizedBox(width: context.s(36), height: context.s(12)),
      SizedBox(
        width: context.s(420),
        height: context.s(90),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (c, a) => ScaleTransition(
              scale: a,
              child: FadeTransition(opacity: a, child: c),
            ),
            child: _clockMsg < 0
                ? const SizedBox.shrink()
                : Text(
                    S.q2SoonTimes[_clockMsg],
                    key: ValueKey(_clockMsg),
                    style: AppText.title(context.s(52), color: AppColors.gold),
                  ),
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final isLie =
        _phase == _ShowerPhase.lie ||
        _phase == _ShowerPhase.calling ||
        _phase == _ShowerPhase.lieEnd;
    final truth = !isLie && _phase != _ShowerPhase.ask;
    final lines = _lines;
    Widget top;
    if (_phase == _ShowerPhase.ask) {
      top = Narrator(key: const ValueKey('q2'), lines: const [S.q2], size: 34);
    } else if (_phase == _ShowerPhase.soonClock ||
        _phase == _ShowerPhase.deafBang) {
      top = const SizedBox.shrink();
    } else {
      top = Narrator(
        key: ValueKey(_phase.name),
        lines: lines,
        size: 36,
        onDone: _lineDone,
      );
    }
    return SceneBackground(
      style: isLie ? BgStyle.alert : BgStyle.scanner,
      snow: false,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_phase == _ShowerPhase.lie) const _AlertPulse(),
          if (truth && _phase != _ShowerPhase.deafBang)
            const SunRays(color: AppColors.green),
          _QuestionFrame(
            topFlex: _phase == _ShowerPhase.ask ? 4 : 3,
            top: top,
            bottom: _bottom(context),
          ),
        ],
      ),
    );
  }
}

/// Viñeta roja suave que late (sin parpadeos rápidos).
class _AlertPulse extends StatefulWidget {
  const _AlertPulse();

  @override
  State<_AlertPulse> createState() => _AlertPulseState();
}

class _AlertPulseState extends State<_AlertPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, _) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 1.0,
            colors: [
              Colors.transparent,
              AppColors.red.withValues(alpha: 0.15 + 0.3 * _c.value),
            ],
            stops: const [0.5, 1],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

// ============================================================== PREGUNTA 3

enum _DecPhase { intro, pick, confirm, thinking, idea, all, end }

class ImpossibleDecisionScreen extends StatefulWidget {
  const ImpossibleDecisionScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<ImpossibleDecisionScreen> createState() =>
      _ImpossibleDecisionScreenState();
}

const _decArts = [Art.gamepad, Art.mic, Art.tv, Art.nutella];

class _ImpossibleDecisionScreenState extends State<ImpossibleDecisionScreen> {
  _DecPhase _phase = _DecPhase.intro;
  int _chosen = -1;
  bool _ready = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    AudioService.instance.duck(0.3);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _go(_DecPhase p) => setState(() {
    _phase = p;
    _ready = false;
  });

  void _all() {
    AudioService.instance.duck(1);
    AudioService.instance.sfx(Sfx.victory, volume: 0.8);
    AudioService.instance.sfx(Sfx.confetti);
    _go(_DecPhase.all);
    _timer = Timer(DevConfig.dur(2200), () {
      if (mounted) setState(() => _phase = _DecPhase.end);
    });
  }

  Widget _card(
    BuildContext context,
    int i, {
    bool big = false,
    VoidCallback? onTap,
  }) {
    final label = S.q3Options[i];
    final chosen = _chosen == i;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: chosen && _phase == _DecPhase.pick ? 0.95 : 1,
        duration: const Duration(milliseconds: 200),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(context.s(28)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _optColors[i].withValues(alpha: 0.85),
                AppColors.deepBlue,
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.5),
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: EdgeInsets.all(context.s(10)),
          child: Column(
            children: [
              Expanded(
                child: FittedBox(child: ArtIcon(_decArts[i], size: 200)),
              ),
              SizedBox(height: context.s(4)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: AppText.title(context.s(big ? 40 : 28)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    switch (_phase) {
      case _DecPhase.intro:
        body = Narrator(
          key: const ValueKey('d-intro'),
          lines: S.q3Intro,
          size: 38,
          extraHold: const {0: 900},
          onDone: () => _go(_DecPhase.pick),
        );
      case _DecPhase.pick:
        body = _QuestionFrame(
          topFlex: 2,
          bottomFlex: 7,
          top: Center(
            child: GlassPanel(
              child: Text(
                S.q3Intro.last,
                style: AppText.body(context.s(30), weight: 800),
              ),
            ),
          ),
          bottom: DelayedReveal(
            child: LayoutBuilder(
              builder: (context, box) {
                final gap = context.s(18);
                return Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          for (final i in [0, 1]) ...[
                            Expanded(
                              child: _card(context, i, onTap: () => _choose(i)),
                            ),
                            if (i == 0) SizedBox(width: gap),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(height: gap),
                    Expanded(
                      child: Row(
                        children: [
                          for (final i in [2, 3]) ...[
                            Expanded(
                              child: _card(context, i, onTap: () => _choose(i)),
                            ),
                            if (i == 2) SizedBox(width: gap),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      case _DecPhase.confirm:
        body = SafeArea(
          child: Padding(
            padding: EdgeInsets.all(context.s(40)),
            child: AdaptiveSplit(
              flex: const [4, 5],
              portraitFlex: const [4, 5],
              gap: context.s(30),
              first: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: context.s(300),
                    maxHeight: context.s(300),
                  ),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.6, end: 1),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.elasticOut,
                      builder: (_, v, child) =>
                          Transform.scale(scale: v, child: child),
                      child: _card(context, _chosen, big: true),
                    ),
                  ),
                ),
              ),
              second: Column(
                children: [
                  Expanded(
                    child: Narrator(
                      key: const ValueKey('d-sure'),
                      lines: const [S.q3Sure],
                      size: 34,
                      onDone: () => setState(() => _ready = true),
                    ),
                  ),
                  SizedBox(
                    height: context.s(210),
                    child: _ready
                        ? DelayedReveal(
                            child: Column(
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  child: BounceButton(
                                    label: S.q3Yes,
                                    color: AppColors.green,
                                    fontSize: 26,
                                    height: 72,
                                    onTap: () => _go(_DecPhase.thinking),
                                  ),
                                ),
                                SizedBox(height: context.s(16)),
                                SizedBox(
                                  width: double.infinity,
                                  child: BounceButton(
                                    label: S.q3Change,
                                    color: AppColors.red,
                                    fontSize: 26,
                                    height: 72,
                                    onTap: () => _go(_DecPhase.pick),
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
        );
      case _DecPhase.thinking:
        body = Narrator(
          key: const ValueKey('d-think'),
          lines: S.q3Thinking,
          size: 46,
          extraHold: const {0: 200, 1: 300},
          onDone: () => Timer(DevConfig.dur(900), () {
            if (mounted) _go(_DecPhase.idea);
          }),
        );
      case _DecPhase.idea:
        body = SafeArea(
          child: Column(
            children: [
              Expanded(
                flex: 4,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final cell = math.min(
                      context.s(170),
                      math.min(box.maxWidth / 2, box.maxHeight / 2),
                    );
                    Widget icon(int i) => TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: 600 + i * 450),
                      curve: Curves.elasticOut,
                      builder: (_, v, child) =>
                          Transform.scale(scale: v, child: child),
                      child: SizedBox(
                        width: cell,
                        height: cell,
                        child: Padding(
                          padding: EdgeInsets.all(cell * 0.08),
                          child: FittedBox(
                            child: ArtIcon(_decArts[i], size: 150),
                          ),
                        ),
                      ),
                    );
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [icon(0), icon(1)],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [icon(2), icon(3)],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                flex: 3,
                child: Narrator(
                  key: const ValueKey('d-idea'),
                  lines: const [S.q3Idea],
                  size: 36,
                  onDone: () => Timer(DevConfig.dur(1200), () {
                    if (mounted) _all();
                  }),
                ),
              ),
            ],
          ),
        );
      case _DecPhase.all:
        body = Center(child: BigPop(S.q3All, size: 96));
      case _DecPhase.end:
        body = SafeArea(
          child: Column(
            children: [
              Expanded(
                flex: 3,
                child: Center(
                  child: Text(
                    S.q3All,
                    style: AppText.title(context.s(60), color: AppColors.gold),
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Narrator(
                  key: const ValueKey('d-end'),
                  lines: const [S.q3End],
                  size: 34,
                  onDone: () => setState(() => _ready = true),
                ),
              ),
              SizedBox(
                height: context.s(120),
                child: _ready
                    ? DelayedReveal(
                        child: BounceButton(
                          label: S.q3Button,
                          color: AppColors.green,
                          fontSize: 32,
                          minWidth: 360,
                          onTap: () => widget.controller.advance(
                            AdventureStage.impossibleDecision,
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        );
    }
    return SceneBackground(
      style: _phase == _DecPhase.intro || _phase == _DecPhase.pick
          ? BgStyle.alert
          : BgStyle.scanner,
      snow: false,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_phase == _DecPhase.all || _phase == _DecPhase.end)
            const Confetti(),
          if (_phase == _DecPhase.intro || _phase == _DecPhase.pick)
            Padding(padding: EdgeInsets.all(context.s(30)), child: body)
          else
            body,
        ],
      ),
    );
  }

  void _choose(int i) {
    if (_phase != _DecPhase.pick) return;
    AudioService.instance.sfx(Sfx.select);
    _chosen = i;
    _go(_DecPhase.confirm);
  }
}
