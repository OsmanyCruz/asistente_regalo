import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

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
import '../debug/dev_hooks.dart';
import 'game_hud.dart';
import 'game_visuals.dart';
import 'nutella_game_controller.dart';

enum _G { intro, legend, countdown, playing, alert, win, lose }

class NutellaGameScreen extends StatefulWidget {
  const NutellaGameScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<NutellaGameScreen> createState() => _NutellaGameScreenState();
}

class _NutellaGameScreenState extends State<NutellaGameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  _G _phase = _G.intro;
  NutellaEngine? _engine;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  final ValueNotifier<int> _frame = ValueNotifier(0);
  final ValueNotifier<int> _score = ValueNotifier(0);
  final ValueNotifier<int> _secs = ValueNotifier(0);
  final ValueNotifier<String?> _message = ValueNotifier(null);
  final List<Timer> _timers = [];
  bool _paused = false;
  bool _resultDone = false;
  bool _won = false;
  // Secuencia de victoria: 0 celebración, 1 «eres Agustina», 2 duda, 3 alerta, 4 cierre.
  int _winStep = 0;
  bool _twist = false;
  bool _forced = false; // llegó por «seguir» tras varios intentos fallidos
  int _finalScore = 0;
  String _countText = '';
  String _alertText = '';
  Size _size = Size.zero;

  // mensajes temporales
  final List<String> _queue = [];
  final Map<String, DateTime> _lastShown = {};
  bool _msgBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _secs.value = GameConfig.live.duration.ceil();
    _ticker = createTicker(_onTick)..start();
    Sprites.preload(gameArts).then((_) {
      if (mounted) _frame.value++;
    });
    AudioService.instance.playMusic(Music.arcade);
    DevHooks.gameResult.addListener(_onDevResult);
    final gp = DevHooks.gamePhase;
    DevHooks.gamePhase = null;
    if (gp != null) {
      _won = true;
      _finalScore = 200;
      _phase = _G.win;
      if (gp == 'twist') {
        _twist = true;
        _winStep = 2;
      }
      AudioService.instance.stopMusic(fadeMs: 0);
    }
  }

  @override
  void dispose() {
    DevHooks.gameResult.removeListener(_onDevResult);
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    for (final t in _timers) {
      t.cancel();
    }
    _frame.dispose();
    _score.dispose();
    _secs.dispose();
    _message.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed &&
        _phase == _G.playing &&
        !_paused) {
      setState(() => _paused = true);
    }
  }

  void _after(int ms, VoidCallback f) => _timers.add(
    Timer(DevConfig.dur(ms), () {
      if (mounted) f();
    }),
  );

  // ------------------------------------------------------------------ juego

  void _onDevResult() {
    final r = DevHooks.gameResult.value;
    final e = _engine;
    if (r == null || e == null || _phase == _G.intro || _phase == _G.legend) {
      return;
    }
    DevHooks.gameResult.value = null;
    e.score = r == 'win' ? e.cfg.target + 10 : 0;
    e.alertShown = true;
    e.awaitingAlert = false;
    e.elapsed = e.cfg.duration;
    e.finished = true;
    _finish();
  }

  void _startRound() {
    final size = _size == Size.zero ? MediaQuery.sizeOf(context) : _size;
    final e = NutellaEngine(
      config: GameConfig.live,
      difficulty: widget.controller.currentDifficulty,
      width: size.width,
      height: size.height,
    );
    e.onCatch = _onCatch;
    e.onNutellaStreak = () => _enqueue(S.msgNutella);
    e.onAlert = _startAlert;
    e.onFinish = _finish;
    _engine = e;
    _score.value = 0;
    _secs.value = e.cfg.duration.ceil();
    _queue.clear();
    _lastShown.clear();
    _message.value = null;
    _paused = false;
    AudioService.instance.playMusic(Music.arcade);
    widget.controller.markStage(AdventureStage.gamePlaying);
    setState(() => _phase = _G.countdown);
    var i = 0;
    void step() {
      if (!mounted) return;
      setState(() => _countText = S.countdown[i]);
      AudioService.instance.sfx(i < 3 ? Sfx.countdown : Sfx.magic);
      i++;
      if (i < S.countdown.length) {
        _after(850, step);
      } else {
        _after(
          700,
          () => setState(() {
            _countText = '';
            _phase = _G.playing;
            _last = Duration.zero;
          }),
        );
      }
    }

    step();
  }

  void _follow(PointerEvent ev, NutellaEngine e) {
    if (_phase != _G.playing || _paused) return;
    // La cesta va exactamente donde está el dedo, sin retraso ni suavizado.
    e.setBasketX(ev.localPosition.dx);
    // En vertical la cesta queda justo encima del dedo para que se vea.
    final lift = ev.kind == PointerDeviceKind.mouse ? 0.5 : 1.2;
    e.setBasketTop(ev.localPosition.dy - e.basketH * lift);
    _frame.value++;
  }

  void _onTick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.0
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final e = _engine;
    if (e == null || _phase != _G.playing || _paused || AppPause.paused) return;
    e.update(dt);
    _frame.value++;
    if (_score.value != e.score) _score.value = e.score;
    final s = e.timeLeft.ceil();
    if (_secs.value != s) _secs.value = s;
  }

  void _onCatch(ItemKind kind, int delta) {
    final a = AudioService.instance;
    switch (kind) {
      case ItemKind.star:
        a.sfx(Sfx.star);
        _enqueue(S.msgStar);
      case ItemKind.shower:
        a.sfx(Sfx.water);
        HapticFeedback.mediumImpact();
        _enqueue(S.msgShower);
      case ItemKind.soap:
        a.sfx(Sfx.bubbles);
        _enqueue(S.msgSoap);
      default:
        a.sfx(Sfx.collect, volume: 0.8);
        HapticFeedback.selectionClick();
    }
  }

  // mensajes temporales sin solaparse ni repetirse constantemente
  void _enqueue(String m) {
    final last = _lastShown[m];
    if (last != null &&
        DateTime.now().difference(last) < const Duration(seconds: 7)) {
      return;
    }
    if (_queue.length >= 2 || _queue.contains(m) || _message.value == m) return;
    _queue.add(m);
    _pump();
  }

  void _pump() {
    if (_msgBusy || _queue.isEmpty) return;
    _msgBusy = true;
    final m = _queue.removeAt(0);
    _lastShown[m] = DateTime.now();
    _message.value = m;
    _after(1600, () {
      _message.value = null;
      _after(250, () {
        _msgBusy = false;
        _pump();
      });
    });
  }

  // ------------------------------------------------------------------ alerta de duchas

  void _startAlert() {
    setState(() => _phase = _G.alert);
    final a = AudioService.instance;
    a.stopMusic(fadeMs: 350);
    a.sfx(Sfx.alert);
    _msgBusy = false;
    _queue.clear();
    _message.value = null;
    final steps = <(String, int, Sfx?)>[
      (S.alertLines[0], 1700, null),
      (S.alertLines[1], 1500, null),
      (S.alertLines[2], 2400, Sfx.alert),
      (S.alertCount[0], 900, Sfx.countdown),
      (S.alertCount[1], 900, Sfx.countdown),
      (S.alertCount[2], 900, Sfx.countdown),
      (S.showerRain, 1700, Sfx.water),
    ];
    void run(int i) {
      if (!mounted) return;
      if (i >= steps.length) {
        _engine?.resumeAfterAlert();
        a.playMusic(Music.epicShower);
        setState(() {
          _phase = _G.playing;
          _last = Duration.zero;
          _alertText = '';
        });
        return;
      }
      setState(() => _alertText = steps[i].$1);
      final s = steps[i].$3;
      if (s != null) a.sfx(s, volume: 0.8);
      _after(steps[i].$2, () => run(i + 1));
    }

    run(0);
  }

  // ------------------------------------------------------------------ resultado

  void _finish() {
    final e = _engine!;
    final a = AudioService.instance;
    _won = e.won;
    _finalScore = e.score;
    _resultDone = false;
    _winStep = 0;
    _twist = false;
    _forced = false;
    _msgBusy = false;
    _message.value = null;
    widget.controller.markStage(AdventureStage.gameResult);
    a.stopMusic(fadeMs: 400);
    if (_won) {
      a.sfx(Sfx.victory);
      a.sfx(Sfx.confetti);
      _after(900, () => a.playMusic(Music.intro));
    } else {
      widget.controller.registerLoss();
      a.sfx(Sfx.incorrect);
    }
    setState(() => _phase = _won ? _G.win : _G.lose);
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(
          child: CustomPaint(painter: ArcadeBackdrop(), size: Size.infinite),
        ),
        // Calienta la tipografía y los emojis de los avisos del juego (casi
        // invisible): así el primer aviso no provoca un tirón al aparecer.
        Positioned(
          left: 0,
          top: 0,
          width: 2,
          height: 2,
          child: IgnorePointer(
            child: ClipRect(
              child: Opacity(
                opacity: 0.01,
                child: Text(
                  [
                    S.msgStar,
                    S.msgShower,
                    S.msgSoap,
                    S.msgNutella,
                    ...S.alertLines,
                    S.showerRain,
                  ].join(' '),
                  maxLines: 1,
                  softWrap: false,
                  style: AppText.title(context.s(30), color: AppColors.gold),
                ),
              ),
            ),
          ),
        ),
        const SceneBackground(
          gradient: false,
          stars: false,
          child: SizedBox.expand(),
        ),
        if (_phase == _G.countdown ||
            _phase == _G.playing ||
            _phase == _G.alert)
          _playfield(context),
        if (_phase == _G.intro || _phase == _G.legend) _intro(context),
        if (_phase == _G.win) _win(context),
        if (_phase == _G.lose) _lose(context),
      ],
    );
  }

  Widget _playfield(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final newSize = box.biggest;
        if (_size != newSize) {
          _size = newSize;
          final e = _engine;
          if (e != null) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => e.resize(newSize.width, newSize.height),
            );
          }
        }
        final e = _engine!;
        return Listener(
          behavior: HitTestBehavior.opaque,
          // La cesta sigue al dedo (o al ratón) de forma absoluta y suavizada:
          // cualquier dedo la mueve y nunca se queda «pegada» a un puntero.
          onPointerDown: (ev) => _follow(ev, e),
          onPointerHover: (ev) {
            if (ev.kind == PointerDeviceKind.mouse) _follow(ev, e);
          },
          onPointerMove: (ev) => _follow(ev, e),
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: GamePainter(e, _frame),
                  size: Size.infinite,
                ),
              ),
              if (_phase == _G.alert) const _WarningLights(),
              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: GameHud(
                    score: _score,
                    secs: _secs,
                    target: e.cfg.target,
                    onPause: () {
                      if (_phase == _G.playing) setState(() => _paused = true);
                    },
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(top: context.s(86)),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: IgnorePointer(
                      child: ValueListenableBuilder<String?>(
                        valueListenable: _message,
                        builder: (_, m, _) => AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          transitionBuilder: (c, a) => ScaleTransition(
                            scale: a,
                            child: FadeTransition(opacity: a, child: c),
                          ),
                          child: m == null
                              ? const SizedBox(height: 1)
                              : Container(
                                  key: ValueKey(m),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: context.s(22),
                                    vertical: context.s(8),
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    m,
                                    style: AppText.title(
                                      context.s(30),
                                      color: AppColors.gold,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_phase == _G.countdown)
                Center(
                  child: _countText.isEmpty
                      ? const SizedBox()
                      : BigPop(
                          _countText,
                          key: ValueKey(_countText),
                          size: 150,
                        ),
                ),
              if (_phase == _G.alert) _alertOverlay(context),
              if (_paused) _pauseOverlay(context),
            ],
          ),
        );
      },
    );
  }

  Widget _alertOverlay(BuildContext context) => IgnorePointer(
    child: Center(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.s(36),
          vertical: context.s(20),
        ),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(context.s(30)),
          border: Border.all(color: AppColors.red, width: 4),
        ),
        child: _alertText.isEmpty
            ? const SizedBox()
            : BigPop(
                _alertText,
                key: ValueKey(_alertText),
                size: _alertText.length <= 4 ? 130 : 46,
                color: _alertText == S.showerRain
                    ? AppColors.ice
                    : AppColors.warmWhite,
              ),
      ),
    ),
  );

  Widget _pauseOverlay(BuildContext context) => Positioned.fill(
    child: ColoredBox(
      color: Colors.black.withValues(alpha: 0.65),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              S.pause,
              style: AppText.title(context.s(70), color: AppColors.gold),
            ),
            SizedBox(height: context.s(24)),
            BounceButton(
              label: S.resume,
              color: AppColors.green,
              minWidth: 360,
              onTap: () => setState(() {
                _paused = false;
                _last = Duration.zero;
              }),
            ),
          ],
        ),
      ),
    ),
  );

  // ------------------------------------------------------------------ intro

  Widget _intro(BuildContext context) {
    final cfg = GameConfig.live;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.s(50),
          context.s(50),
          context.s(50),
          context.s(30),
        ),
        child: AdaptiveSplit(
          flex: const [6, 4],
          portraitFlex: const [7, 3],
          gap: context.s(30),
          first: _phase == _G.intro
              ? Narrator(
                  key: const ValueKey('game-intro'),
                  lines: [...S.gameIntro, ...S.gameInstructions],
                  size: 34,
                  holdAtEnd: true,
                  onDone: () => setState(() {
                    _phase = _G.legend;
                  }),
                )
              : _legend(context, cfg),
          second: const Center(child: _Demo()),
        ),
      ),
    );
  }

  Widget _legend(BuildContext context, GameConfig cfg) {
    const items = [
      (Art.nutella, '+10'),
      (Art.mic, '+15'),
      (Art.gamepad, '+20'),
      (Art.star, '+50'),
      (Art.soap, '-10'),
      (Art.shower, '-20'),
    ];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GlassPanel(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: context.s(22),
            runSpacing: context.s(10),
            children: [
              for (final (art, pts) in items)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ArtIcon(art, size: context.s(84)),
                    Text(
                      pts,
                      style: AppText.title(
                        context.s(30),
                        color: pts.startsWith('+')
                            ? AppColors.gold
                            : AppColors.red,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        SizedBox(height: context.s(14)),
        Text(
          'Objetivo: ${cfg.target} puntos en ${cfg.duration.round()} segundos',
          textAlign: TextAlign.center,
          style: AppText.title(context.s(30), color: AppColors.ice),
        ),
        SizedBox(height: context.s(18)),
        DelayedReveal(
          child: BounceButton(
            label: S.ready,
            color: AppColors.green,
            fontSize: 36,
            height: 88,
            minWidth: 380,
            onTap: _startRound,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------ resultados

  // ------------------------------------------------------------------ victoria y giro

  void _skipToVictory() {
    final a = AudioService.instance;
    a.sfx(Sfx.victory);
    a.sfx(Sfx.confetti);
    _after(900, () => a.playMusic(Music.intro));
    setState(() {
      _forced = true;
      _won = true;
      _winStep = 0;
      _twist = false;
      _resultDone = false;
      _phase = _G.win;
    });
  }

  void _celebrate() {
    _after(600, () {
      AudioService.instance.sfx(Sfx.star);
      setState(() => _winStep = 1);
      _after(3000, _enterTwist);
    });
  }

  void _enterTwist() {
    final a = AudioService.instance;
    a.stopMusic(fadeMs: 300);
    a.sfx(Sfx.incorrect, volume: 0.5);
    setState(() {
      _twist = true;
      _winStep = 2;
    });
  }

  void _twistAlert() {
    _after(900, () {
      AudioService.instance.sfx(Sfx.alert, volume: 0.35);
      setState(() => _winStep = 3);
      _after(2200, () => setState(() => _winStep = 4));
    });
  }

  Widget _winBody(BuildContext context) {
    switch (_winStep) {
      case 0:
        return Narrator(
          key: const ValueKey('win-lines'),
          lines: _forced ? S.winSkipped : S.win1,
          size: 32,
          onDone: _celebrate,
        );
      case 1:
        return Center(
          child: BigPop(S.winBig, key: const ValueKey('win-big'), size: 58),
        );
      case 2:
        return Narrator(
          key: const ValueKey('twist-lines'),
          lines: S.twist,
          size: 32,
          holdAtEnd: true,
          onDone: _twistAlert,
        );
      case 3:
        return Center(
          child: BigPop(
            S.twistBig,
            key: const ValueKey('twist-big'),
            size: 46,
            color: AppColors.red,
          ),
        );
      default:
        return Narrator(
          key: const ValueKey('twist-end'),
          lines: S.twistEnd,
          size: 32,
          onDone: () => setState(() => _resultDone = true),
        );
    }
  }

  Widget _win(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Positioned.fill(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 900),
          color: AppColors.night.withValues(alpha: _twist ? 0.88 : 0.6),
        ),
      ),
      AnimatedOpacity(
        duration: const Duration(milliseconds: 1200),
        opacity: _twist ? 0 : 1,
        child: const Stack(
          fit: StackFit.expand,
          children: [
            SunRays(),
            Confetti(),
            FloatingArt(art: Art.star, count: 14),
          ],
        ),
      ),
      SafeArea(
        child: Padding(
          padding: EdgeInsets.all(context.s(36)),
          child: AdaptiveSplit(
            flex: const [4, 6],
            portraitFlex: const [3, 7],
            gap: 0,
            first: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.elasticOut,
                builder: (_, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: FittedBox(
                  child: _twist
                      ? const Text('🤔', style: TextStyle(fontSize: 220))
                      : ArtIcon(Art.trophy, size: 300),
                ),
              ),
            ),
            second: Column(
              children: [
                if (!_twist)
                  Text(
                    S.winTitle,
                    style: AppText.title(context.s(54), color: AppColors.gold),
                  ),
                if (!_twist && !_forced)
                  Text('⭐ $_finalScore', style: AppText.title(context.s(44))),
                Expanded(child: _winBody(context)),
                SizedBox(
                  height: context.s(110),
                  child: _winStep == 4 && _resultDone
                      ? DelayedReveal(
                          child: BounceButton(
                            label: S.again,
                            color: AppColors.red,
                            fontSize: 32,
                            height: 86,
                            minWidth: 340,
                            onTap: () => widget.controller.advance(
                              AdventureStage.gameResult,
                            ),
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
  );

  Widget _lose(BuildContext context) {
    final losses = widget.controller.gameLosses;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: ColoredBox(color: AppColors.night.withValues(alpha: 0.7)),
        ),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.all(context.s(36)),
            child: Column(
              children: [
                Text(
                  '⭐ $_finalScore / ${GameConfig.live.target}',
                  style: AppText.title(context.s(54), color: AppColors.gold),
                ),
                Expanded(
                  child: Narrator(
                    key: ValueKey('lose-$losses'),
                    lines: S.lose,
                    size: 38,
                    onDone: () => setState(() => _resultDone = true),
                  ),
                ),
                SizedBox(
                  height: context.s(120),
                  child: _resultDone
                      ? DelayedReveal(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            spacing: context.s(24),
                            runSpacing: context.s(12),
                            children: [
                              BounceButton(
                                label: losses >= 4 ? S.loseEasy : S.retry,
                                color: AppColors.red,
                                fontSize: 30,
                                minWidth: 360,
                                onTap: () {
                                  if (losses >= 4) {
                                    widget.controller.difficulty =
                                        Difficulty.veryEasy;
                                  }
                                  _startRound();
                                },
                              ),
                              if (losses >= 4)
                                BounceButton(
                                  label: S.loseContinue,
                                  color: AppColors.green,
                                  fontSize: 30,
                                  minWidth: 360,
                                  onTap: _skipToVictory,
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
      ],
    );
  }
}

/// Luces de advertencia suaves (sin parpadeos rápidos).
class _WarningLights extends StatefulWidget {
  const _WarningLights();

  @override
  State<_WarningLights> createState() => _WarningLightsState();
}

class _WarningLightsState extends State<_WarningLights>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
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
            radius: 1.1,
            colors: [
              Colors.transparent,
              AppColors.red.withValues(alpha: 0.18 + 0.2 * _c.value),
            ],
            stops: const [0.45, 1],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

/// Demostración animada de la cesta atrapando objetos.
class _Demo extends StatefulWidget {
  const _Demo();

  @override
  State<_Demo> createState() => _DemoState();
}

class _DemoState extends State<_Demo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s(340);
    return Container(
      width: s,
      height: s * 1.05,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(context.s(26)),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.45),
          width: 3,
        ),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xCC0A1030), Color(0xCC3A3A8F)],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => CustomPaint(painter: _DemoPainter(_c.value * 6)),
      ),
    );
  }
}

class _DemoPainter extends CustomPainter {
  _DemoPainter(this.t);
  final double t;
  static const _arts = [Art.nutella, Art.mic, Art.star, Art.gamepad];

  double _bx(double time, double w) =>
      w * (0.5 + 0.28 * math.sin(2 * math.pi * time / 6 * 2));

  @override
  void paint(Canvas c, Size s) {
    final isz = s.width * 0.2;
    final bw = s.width * 0.34, bh = bw * 0.62;
    final top = s.height - bh - s.height * 0.04;
    const cycle = 1.5;
    for (var n = -1; n < 5; n++) {
      final t0 = n * cycle;
      final p = (t - t0) / cycle;
      if (p < 0 || p > 1) continue;
      final landX = _bx(t0 + cycle, s.width);
      final y = -isz + (top + bh * 0.1) * p;
      paintArt(
        _arts[n.abs() % _arts.length],
        c,
        Rect.fromCenter(center: Offset(landX, y), width: isz, height: isz),
      );
    }
    // un decorado: una ducha cae sin ser atrapada
    final sp = (t % 3) / 3;
    paintArt(
      Art.shower,
      c,
      Rect.fromCenter(
        center: Offset(
          s.width * (0.12 + 0.1 * ((t ~/ 3) % 2) * 6),
          sp * s.height,
        ),
        width: isz,
        height: isz,
      ),
    );
    paintBasket(c, Rect.fromLTWH(_bx(t, s.width) - bw / 2, top, bw, bh), 0);
  }

  @override
  bool shouldRepaint(_DemoPainter old) => old.t != t;
}
