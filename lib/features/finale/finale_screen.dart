import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/art/art.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_config.dart';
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
import '../debug/dev_hooks.dart';
import '../family_missions/config/family_missions_strings.dart';
import '../family_missions/widgets/santa_envelope.dart';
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
      case AdventureStage.emotionalMessage:
        return _Emotional(key: const ValueKey('emo'), controller: controller);
      case AdventureStage.christmasEnding:
        return const ChristmasEnding(key: ValueKey('end'));
      case AdventureStage.finalLocation:
        return _GiftLocation(
          key: const ValueKey('loc-final'),
          controller: controller,
          finalAttempt: true,
        );
      default:
        return _GiftLocation(
          key: const ValueKey('loc'),
          controller: controller,
          finalAttempt: false,
        );
    }
  }
}

// ------------------------------------------------------------ localización

enum _Loc { unlocked, search, located, error, blocked, wtf, message, distance }

/// Radar de localización. Se usa dos veces con la misma base:
///  · primer intento: busca, localiza y de pronto aparece el bloqueo + sobre.
///  · intento definitivo: desbloqueo, nueva búsqueda y cuenta de metros.
class _GiftLocation extends StatefulWidget {
  const _GiftLocation({
    super.key,
    required this.controller,
    required this.finalAttempt,
  });
  final AdventureController controller;
  final bool finalAttempt;

  @override
  State<_GiftLocation> createState() => _GiftLocationState();
}

class _GiftLocationState extends State<_GiftLocation>
    with TickerProviderStateMixin {
  late final AnimationController _p = AnimationController(
    vsync: this,
    duration: DevConfig.dur(widget.finalAttempt ? 6000 : 9000),
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  Timer? _ping;
  final List<Timer> _timers = [];
  int _msg = -1;
  int _dist = 0;
  late _Loc _phase = widget.finalAttempt ? _Loc.unlocked : _Loc.search;
  bool _pressed = false;
  bool _advanced = false;

  AdventureStage get _stage => widget.finalAttempt
      ? AdventureStage.finalLocation
      : AdventureStage.giftLocation;

  @override
  void initState() {
    super.initState();
    _p.addListener(() {
      final m = (_p.value * 3).floor().clamp(0, 2);
      if (m != _msg && _phase == _Loc.search) setState(() => _msg = m);
    });
    _ping = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (_phase == _Loc.search && !AppPause.paused) {
        AudioService.instance.sfx(Sfx.radar, volume: 0.6);
      }
    });
    if (widget.finalAttempt) {
      AudioService.instance.sfx(Sfx.magic);
      _after(2200, _startSearch);
    } else {
      _startSearch();
    }
    final dbg = DevHooks.locationPhase;
    DevHooks.locationPhase = null;
    if (dbg == 'error') _after(100, _showError);
  }

  void _after(int ms, VoidCallback f) => _timers.add(
    Timer(DevConfig.dur(ms), () {
      if (mounted) f();
    }),
  );

  void _startSearch() {
    setState(() {
      _phase = _Loc.search;
      _msg = 0;
    });
    AudioService.instance.sfx(Sfx.radar, volume: 0.6);
    _p.forward().whenComplete(_located);
  }

  void _located() {
    if (!mounted || _phase != _Loc.search) return;
    final a = AudioService.instance;
    a.sfx(Sfx.correct);
    a.sfx(Sfx.magic, volume: 0.7);
    setState(() => _phase = _Loc.located);
    if (widget.finalAttempt) {
      _after(1800, _startDistance);
    } else {
      _after(1500, _showError);
    }
  }

  // ----- intento 1: error súbito -----

  void _showError() {
    if (!mounted || _phase == _Loc.error) return;
    final a = AudioService.instance;
    unawaited(a.stopMusic(fadeMs: 100));
    a.sfx(Sfx.alert);
    a.sfx(Sfx.incorrect);
    _shake.forward(from: 0);
    setState(() => _phase = _Loc.error);
    _after(2300, () {
      a.sfx(Sfx.escape, volume: 0.7);
      setState(() => _phase = _Loc.blocked);
    });
    _after(4200, () => setState(() => _phase = _Loc.wtf));
  }

  void _wtfDone() {
    if (_phase != _Loc.wtf) return;
    _after(1500, () {
      AudioService.instance.sfx(Sfx.phone);
      setState(() => _phase = _Loc.message);
    });
  }

  // ----- intento definitivo: metros -----

  void _startDistance() {
    setState(() {
      _phase = _Loc.distance;
      _dist = 0;
    });
    void step() {
      if (!mounted) return;
      if (_dist < M.distances.length) {
        AudioService.instance.sfx(Sfx.radar, volume: 0.4 + 0.1 * _dist);
        _after(1250, () {
          setState(() => _dist++);
          step();
        });
      } else {
        AudioService.instance.sfx(Sfx.magic);
        AudioService.instance.sfx(Sfx.victory, volume: 0.6);
        _after(3800, () {
          if (_advanced) return;
          _advanced = true;
          widget.controller.advance(_stage);
        });
      }
    }

    AudioService.instance.sfx(Sfx.radar, volume: 0.4);
    step();
  }

  @override
  void dispose() {
    _ping?.cancel();
    for (final t in _timers) {
      t.cancel();
    }
    _shake.dispose();
    _p.dispose();
    super.dispose();
  }

  String get _text {
    switch (_phase) {
      case _Loc.unlocked:
        return M.unlocked;
      case _Loc.search:
        if (widget.finalAttempt) {
          return _msg <= 0 ? M.updating : M.radar[_msg.clamp(1, 2)];
        }
        return _msg < 0 ? M.radar[0] : M.radar[_msg];
      case _Loc.located:
        return M.located;
      case _Loc.distance:
        return _dist < M.distances.length ? M.distances[_dist] : M.located;
      default:
        return '';
    }
  }

  Widget _errorView(BuildContext context) {
    final blocked = _phase != _Loc.error;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ArtIcon(Art.lock, size: context.s(blocked ? 150 : 190)),
          ),
        ),
        SizedBox(height: context.s(14)),
        if (_phase == _Loc.error)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: BigPop(M.errorBig, size: 64, color: AppColors.red),
          )
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              M.blocked,
              textAlign: TextAlign.center,
              style: AppText.title(context.s(42), color: AppColors.red),
            ),
          ),
        if (_phase == _Loc.wtf || _phase == _Loc.message) ...[
          SizedBox(height: context.s(10)),
          if (_phase == _Loc.wtf)
            SizedBox(
              height: context.s(220),
              child: Narrator(
                key: const ValueKey('loc-wtf'),
                lines: M.whatsGoingOn,
                merge: false,
                size: 34,
                onDone: _wtfDone,
              ),
            ),
        ],
      ],
    );
  }

  Widget _messageView(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      GlassPanel(
        color: AppColors.night,
        child: Text(
          M.message,
          textAlign: TextAlign.center,
          style: AppText.title(
            context.s(context.isPortrait ? 44 : 46),
            color: AppColors.gold,
          ),
        ),
      ),
      SizedBox(height: context.s(10)),
      Flexible(
        child: FittedBox(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.6, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (_, v, c) => Transform.scale(scale: v, child: c),
            child: const SantaEnvelope(open: 0, width: 300),
          ),
        ),
      ),
      SizedBox(height: context.s(10)),
      DelayedReveal(
        delay: const Duration(milliseconds: 800),
        child: BounceButton(
          label: M.openMessage,
          color: AppColors.green,
          fontSize: 30,
          minWidth: 340,
          onTap: () {
            if (_pressed) return;
            _pressed = true;
            widget.controller.advance(AdventureStage.giftLocation);
          },
        ),
      ),
    ],
  );

  Widget _info(BuildContext context) {
    final found = _phase == _Loc.located || _phase == _Loc.distance;
    final text = _text;
    final distance = _phase == _Loc.distance;
    final last = distance && _dist >= M.distances.length;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GlassPanel(
          color: found ? AppColors.gold : AppColors.night,
          child: SizedBox(
            height: context.s(distance ? 190 : 120),
            width: double.infinity,
            child: Center(
              child: last
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          M.distanceLabel,
                          style: AppText.title(
                            context.s(26),
                            color: AppColors.warmWhite,
                          ),
                        ),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: BigPop(M.distanceFinal, size: 64),
                          ),
                        ),
                      ],
                    )
                  : AnimatedSwitcher(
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
                            context.s(distance ? 76 : 38),
                            color: found ? AppColors.gold : AppColors.warmWhite,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
        SizedBox(height: context.s(24)),
        if (!distance)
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
                  _msg >= i || found
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: AppColors.green,
                  size: context.s(30),
                ),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final errorMode =
        _phase == _Loc.error || _phase == _Loc.blocked || _phase == _Loc.wtf;
    final found = _phase == _Loc.located || _phase == _Loc.distance;
    Widget content;
    if (_phase == _Loc.message) {
      content = _messageView(context);
    } else if (errorMode) {
      content = _errorView(context);
    } else {
      content = AdaptiveSplit(
        flex: const [5, 5],
        portraitFlex: const [5, 4],
        gap: context.s(30),
        first: Center(
          child: FittedBox(child: AnimatedRadar(found: found, size: 420)),
        ),
        second: _info(context),
      );
    }
    return AnimatedBuilder(
      animation: _shake,
      builder: (_, child) => Transform.translate(
        offset: Offset(
          math.sin(_shake.value * 40) * 12 * (1 - _shake.value),
          0,
        ),
        child: child,
      ),
      child: SceneBackground(
        style: widget.finalAttempt ? BgStyle.finale : BgStyle.scanner,
        lights: true,
        snow: widget.finalAttempt,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (errorMode)
              ColoredBox(color: AppColors.red.withValues(alpha: 0.18)),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.all(context.s(40)),
                child: content,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ mensaje emotivo

enum _Em { lines, noHair, love, done }

/// Desenlace cálido: baja el humor poco a poco, sin efectos de error.
class _Emotional extends StatefulWidget {
  const _Emotional({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<_Emotional> createState() => _EmotionalState();
}

class _EmotionalState extends State<_Emotional> {
  _Em _p = _Em.lines;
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

  void _toNoHair() => _after(2000, () => setState(() => _p = _Em.noHair));

  void _toLove() => _after(1200, () {
    AudioService.instance.sfx(Sfx.heartbeat, volume: 0.6);
    setState(() => _p = _Em.love);
    // «Te quiere muchísimo» se queda a la vista al menos 3 s.
    _after(4200, () {
      if (_p == _Em.love) {
        widget.controller.advance(AdventureStage.emotionalMessage);
      }
    });
  });

  Widget _body(BuildContext context) {
    switch (_p) {
      case _Em.lines:
        return Narrator(
          key: const ValueKey('emo-lines'),
          lines: M.emotional,
          merge: false,
          size: 38,
          bold: true,
          onDone: _toNoHair,
        );
      case _Em.noHair:
        return Narrator(
          key: const ValueKey('emo-nohair'),
          lines: M.noHair,
          merge: false,
          size: 40,
          bold: true,
          onDone: _toLove,
        );
      case _Em.love:
      case _Em.done:
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: BigPop(M.loveYou, size: 86, color: AppColors.pink),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) => SceneBackground(
    style: BgStyle.finale,
    lights: true,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const FloatingArt(art: Art.star, count: 10),
        FloatingArt(art: Art.heart, count: _p == _Em.love ? 12 : 4),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.all(context.s(50)),
            child: _body(context),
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
                      lines: M.ending,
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
                                M.merry,
                                key: const ValueKey('merry'),
                                size: 54,
                              ),
                            ),
                          ),
                          SizedBox(height: context.s(14)),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: BigPop(
                              M.question,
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
                                M.giftLine,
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
