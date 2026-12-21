import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding;

import '../../core/art/art.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_config.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/mic_service.dart';
import '../../core/services/voice_detector.dart';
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
import '../finale/animated_radar.dart';
import 'finger_scan.dart';
import 'mic_view.dart';
import 'mom_counter.dart';

enum MomPhase {
  intro,
  counting,
  flood,
  prepare,
  listening,
  searching,
  callMom,
  momScan,
  participants,
  fallback,
}

/// Dinámica 4: detector de mamá (contador, invasión de «mamá», micrófono
/// que solo mide intensidad y escáner de huella ficticio de mamá).
class MomDetectorScreen extends StatefulWidget {
  const MomDetectorScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<MomDetectorScreen> createState() => _MomDetectorScreenState();
}

class _MomDetectorScreenState extends State<MomDetectorScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  MomPhase _phase = MomPhase.intro;

  // intro
  int _introStep = 0; // 0 texto, 1 «¡TU MAMÁ!», 2 experta + botón
  bool _meReady = false;
  // conteo
  int _countStep = 0; // 0 texto, 1 contador
  bool _counted = false;
  // preparación
  bool _prepReady = false;
  // escucha
  MicService? _mic;
  StreamSubscription<double>? _sub;
  final VoiceDetector _voice = VoiceDetector();
  final ValueNotifier<double> _level = ValueNotifier(0);
  final ValueNotifier<double> _progress = ValueNotifier(0);
  bool _calibrated = false;
  List<String>? _hint;
  bool _showFallbackButton = false;
  bool _micPaused = false;
  int _searchIdx = 0;
  // fallback / cierre
  bool _fallbackReady = false;

  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: DevConfig.dur(900),
  );
  final List<Timer> _timers = [];
  Timer? _hintTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final p = DevHooks.momPhase;
    DevHooks.momPhase = null;
    if (p != null) {
      for (final v in MomPhase.values) {
        if (v.name == p) _phase = v;
      }
      if (_phase == MomPhase.counting) _countStep = 1;
      if (_phase == MomPhase.flood) _counted = true;
    }
    AudioService.instance.sfxBlocked = false;
    if (_phase == MomPhase.flood) _startFlood();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _releaseMic();
    _restoreAudio();
    for (final t in _timers) {
      t.cancel();
    }
    _hintTimer?.cancel();
    _exit.dispose();
    _level.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _phase == MomPhase.listening) {
      // Al ir a segundo plano se suelta el micrófono de inmediato.
      _releaseMic();
      _restoreAudio();
      setState(() {
        _phase = MomPhase.prepare;
        _prepReady = true;
        _micPaused = true;
      });
    }
  }

  void _after(int ms, VoidCallback f) => _timers.add(
    Timer(DevConfig.dur(ms), () {
      if (mounted) f();
    }),
  );

  void _go(MomPhase p) {
    if (!mounted) return;
    setState(() => _phase = p);
  }

  // ------------------------------------------------------------ audio

  void _quietAudio() {
    final a = AudioService.instance;
    // Micrófono simulado: la música y los efectos siguen sonando.
    a.stopLoop();
  }

  void _restoreAudio() {
    final a = AudioService.instance;
    a.sfxBlocked = false;
    a.duck(1);
  }

  // ------------------------------------------------------------ micrófono

  Future<void> _activate() async {
    if (_phase == MomPhase.listening) return;
    _voice.reset();
    _calibrated = false;
    _hint = null;
    _showFallbackButton = false;
    _micPaused = false;
    _level.value = 0;
    _quietAudio();
    setState(() => _phase = MomPhase.listening);
    // Los temporizadores arrancan antes de pedir el permiso: si el sistema
    // retrasa o bloquea el diálogo, igualmente aparece la alternativa.
    _timers.add(
      Timer(Duration(milliseconds: MicConfig.fallbackMs), () {
        if (mounted && _phase == MomPhase.listening) {
          setState(() => _showFallbackButton = true);
        }
      }),
    );
    // No escuchar indefinidamente.
    _timers.add(
      Timer(const Duration(seconds: 45), () async {
        if (mounted && _phase == MomPhase.listening) {
          await _releaseMic();
          _restoreAudio();
          _go(MomPhase.fallback);
        }
      }),
    );
    final mic = MicService.create();
    _mic = mic;
    final status = await mic.start();
    if (!mounted || _mic != mic) {
      await mic.stop();
      return;
    }
    if (status != MicStatus.ready) {
      await _releaseMic();
      _restoreAudio();
      _go(MomPhase.fallback);
      return;
    }
    _sub = mic.levels.listen(_onLevel, onError: (_) {});
  }

  void _onLevel(double db) {
    if (_phase != MomPhase.listening) return;
    final r = _voice.update(
      db,
      SchedulerBinding.instance.currentSystemFrameTimeStamp.inMilliseconds,
    );
    _level.value = r.level;
    // La barra sube rápido con la voz y baja despacio si te callas.
    final target = r.progress;
    _progress.value = target > _progress.value
        ? _progress.value + (target - _progress.value) * 0.35
        : (_progress.value - 0.012).clamp(0.0, 1.0);
    if (kDebugMode) {
      DevHooks.micInfo.value =
          '${db.toStringAsFixed(0)} dB · ruido ${_voice.noiseDb.toStringAsFixed(0)} · '
          'nivel ${(r.level * 100).round()} voz ${_voice.voiceMs}';
    }
    if (r.calibrated && !_calibrated) {
      setState(() => _calibrated = true);
    }
    switch (r.event) {
      case VoiceEvent.silenceHint:
        _showHint(S.micNoSound);
      case VoiceEvent.lowVolume:
        _showHint(S.micLow);
      case VoiceEvent.success:
        // Fuera del evento del stream: cancelar la suscripción desde dentro
        // de su propio listener no completa nunca.
        Timer.run(_onVoice);
      case VoiceEvent.none:
        break;
    }
  }

  void _showHint(List<String> lines) {
    _hintTimer?.cancel();
    setState(() => _hint = lines);
    _hintTimer = Timer(const Duration(milliseconds: 3800), () {
      if (mounted) setState(() => _hint = null);
    });
  }

  Future<void> _onVoice() async {
    if (_phase != MomPhase.listening) return;
    _progress.value = 1;
    // El micrófono se libera en cuanto hay detección.
    await _releaseMic();
    if (!mounted) return;
    _hintTimer?.cancel();
    _hint = null;
    final a = AudioService.instance;
    a.sfxBlocked = false;
    a.duck(1);
    a.sfx(Sfx.correct);
    a.sfx(Sfx.radar, volume: 0.7);
    _searchIdx = 0;
    setState(() => _phase = MomPhase.searching);
    _after(750, () => setState(() => _searchIdx = 1));
    _after(1500, () => setState(() => _searchIdx = 2));
    _after(2400, () => _go(MomPhase.callMom));
  }

  Future<void> _releaseMic() async {
    final sub = _sub;
    final mic = _mic;
    _sub = null;
    _mic = null;
    unawaited(sub?.cancel());
    await mic?.stop();
  }

  // ------------------------------------------------------------ flujo

  void _startFlood() {
    AudioService.instance.sfx(Sfx.alert, volume: 0.5);
    _after(3300, () {
      AudioService.instance.sfx(Sfx.whoosh);
      _exit.forward().whenComplete(() {
        if (mounted) _go(MomPhase.prepare);
      });
    });
  }

  void _momHere() {
    _releaseMic();
    _restoreAudio();
    AudioService.instance.sfx(Sfx.select);
    _go(MomPhase.callMom);
  }

  // ------------------------------------------------------------ vistas

  Widget _popText(BuildContext context, String text, double size, Color c) =>
      LayoutBuilder(
        builder: (context, box) => TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(
            scale: 0.3 + 0.7 * v,
            child: Opacity(opacity: v.clamp(0.0, 1.0), child: child),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: AppText.title(context.s(size), color: c),
              ),
            ),
          ),
        ),
      );

  Widget _intro(BuildContext context) {
    switch (_introStep) {
      case 0:
        return Narrator(
          key: const ValueKey('mi-text'),
          holdAtEnd: true,
          lines: S.momIntro,
          size: 36,
          onDone: () => _after(100, () {
            AudioService.instance.sfx(Sfx.heartbeat, volume: 0.7);
            setState(() => _introStep = 1);
            _after(2400, () => setState(() => _introStep = 2));
          }),
        );
      case 1:
        return Stack(
          fit: StackFit.expand,
          children: [
            const FloatingArt(art: Art.heart, count: 22),
            Center(child: _popText(context, S.momBig, 78, AppColors.pink)),
          ],
        );
      default:
        return Column(
          children: [
            Expanded(
              child: Narrator(
                key: const ValueKey('mi-expert'),
                lines: const [S.momExpert],
                size: 36,
                onDone: () => setState(() => _meReady = true),
              ),
            ),
            SizedBox(
              height: context.s(120),
              child: _meReady
                  ? DelayedReveal(
                      child: BounceButton(
                        label: S.me,
                        color: AppColors.green,
                        fontSize: 32,
                        minWidth: 280,
                        onTap: () => setState(() {
                          _phase = MomPhase.counting;
                        }),
                      ),
                    )
                  : null,
            ),
          ],
        );
    }
  }

  Widget _counting(BuildContext context) {
    if (_countStep == 0) {
      return Narrator(
        key: const ValueKey('mc-text'),
        holdAtEnd: true,
        lines: S.momCount,
        size: 36,
        onDone: () => _after(500, () => setState(() => _countStep = 1)),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.s(8)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: MomCounter(
              onDone: () {
                AudioService.instance.sfx(Sfx.alert, volume: 0.5);
                setState(() => _counted = true);
                // La cifra se queda un momento y empieza la invasión.
                _after(1100, () {
                  setState(() => _phase = MomPhase.flood);
                  _startFlood();
                });
              },
            ),
          ),
        ),
        SizedBox(height: context.s(24)),
        SizedBox(
          height: context.s(90),
          child: _counted
              ? GlassPanel(
                  color: AppColors.red,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      S.momStillCounting,
                      style: AppText.title(
                        context.s(38),
                        color: AppColors.gold,
                      ),
                    ),
                  ),
                )
              : null,
        ),
      ],
    );
  }

  Widget _flood(BuildContext context) => Center(
    child: GlassPanel(
      color: AppColors.red,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          S.momStillCounting,
          style: AppText.title(context.s(38), color: AppColors.gold),
        ),
      ),
    ),
  );

  Widget _prepare(BuildContext context) => Column(
    children: [
      Expanded(
        flex: 3,
        child: _micPaused
            ? const SizedBox.shrink()
            : Narrator(
                key: const ValueKey('mp-text'),
                lines: S.momPrepare,
                size: 36,
                onDone: () => setState(() => _prepReady = true),
              ),
      ),
      Expanded(
        flex: 4,
        child: Center(
          child: ValueListenableBuilder<double>(
            valueListenable: _level,
            builder: (_, v, _) => MicView(level: _level),
          ),
        ),
      ),
      SizedBox(
        height: context.s(120),
        child: _prepReady
            ? DelayedReveal(
                child: BounceButton(
                  label: S.activate,
                  color: AppColors.red,
                  fontSize: 30,
                  minWidth: 340,
                  onTap: _activate,
                ),
              )
            : null,
      ),
    ],
  );

  Widget _listening(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Column(
        children: [
          SizedBox(
            height: context.s(110),
            child: Center(
              child: GlassPanel(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: FittedBox(
                    key: ValueKey(_hint?.join() ?? (_calibrated ? 'l' : 'c')),
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _hint != null
                          ? _hint!.join('\n')
                          : (_calibrated ? S.micListening : S.micCalibrating),
                      textAlign: TextAlign.center,
                      style: AppText.title(
                        context.s(30),
                        color: _hint != null
                            ? AppColors.gold
                            : AppColors.warmWhite,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: ValueListenableBuilder<double>(
              valueListenable: _level,
              builder: (_, v, _) => MicView(
                level: _level,
                progress: _progress,
                active: _calibrated,
              ),
            ),
          ),
          SizedBox(
            height: context.s(110),
            child: _showFallbackButton
                ? DelayedReveal(
                    child: BounceButton(
                      label: S.momHere,
                      color: AppColors.magic,
                      fontSize: 26,
                      minWidth: 320,
                      onTap: _momHere,
                    ),
                  )
                : null,
          ),
        ],
      ),
    ],
  );

  Widget _searching(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Expanded(
        child: Center(
          child: FittedBox(child: AnimatedRadar(found: false, size: 360)),
        ),
      ),
      SizedBox(
        height: context.s(100),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: FittedBox(
              key: ValueKey(_searchIdx),
              fit: BoxFit.scaleDown,
              child: Text(
                S.micFound[_searchIdx.clamp(0, 2)],
                style: AppText.title(context.s(36), color: AppColors.gold),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _callMom(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const FloatingArt(art: Art.heart, count: 14),
      Column(
        children: [
          Expanded(
            flex: 4,
            child: Center(
              child: _popText(context, S.momCallBig, 54, AppColors.warmWhite),
            ),
          ),
          Expanded(
            flex: 3,
            child: Narrator(
              key: const ValueKey('call-ask'),
              holdAtEnd: true,
              lines: const [S.momScanAsk],
              size: 32,
              onDone: () => _go(MomPhase.momScan),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _momScan(BuildContext context) => FingerScanner(
    title: S.momScanTitle,
    instruction: S.momScanInstruction,
    messages: S.momScanMessages,
    doneText: S.momScanDone,
    lifted: S.momScanLifted,
    color: AppColors.pink,
    patience: true,
    celebration: const [Art.heart, Art.star],
    onFinish: _restoreAudio,
    onComplete: () => _go(MomPhase.participants),
  );

  Widget _fallback(BuildContext context) => Column(
    children: [
      Expanded(
        child: Narrator(
          key: const ValueKey('fb-text'),
          lines: S.micFallback,
          size: 34,
          onDone: () => setState(() => _fallbackReady = true),
        ),
      ),
      SizedBox(
        height: context.s(120),
        child: _fallbackReady
            ? DelayedReveal(
                child: BounceButton(
                  label: S.momHere,
                  color: AppColors.magic,
                  fontSize: 28,
                  minWidth: 340,
                  onTap: _momHere,
                ),
              )
            : null,
      ),
    ],
  );

  // Confirmación de ambas: 0 «¡Perfecto!», 1 Agustina, 2 mamá, 3 «ya tenemos
  // a todas», 4 «casi todas» + botón.
  int _pStep = 0;
  bool _pStarted = false;
  bool _pButton = false;

  void _startParticipants() {
    if (_pStarted) return;
    _pStarted = true;
    final a = AudioService.instance;
    a.sfx(Sfx.victory, volume: 0.7);
    _after(1700, () {
      a.sfx(Sfx.correct);
      setState(() => _pStep = 1);
    });
    _after(2900, () {
      a.sfx(Sfx.correct);
      setState(() => _pStep = 2);
    });
    _after(4200, () => setState(() => _pStep = 3));
  }

  Widget _checkRow(BuildContext context, String emoji, String text, bool on) =>
      AnimatedOpacity(
        duration: const Duration(milliseconds: 400),
        opacity: on ? 1 : 0,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 500),
          curve: Curves.elasticOut,
          scale: on ? 1 : 0.6,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: context.s(6)),
            child: GlassPanel(
              color: AppColors.green,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: context.s(56),
                    height: context.s(56),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.deepBlue,
                      border: Border.all(color: AppColors.gold, width: 3),
                    ),
                    child: Text(
                      emoji,
                      style: TextStyle(fontSize: context.s(32)),
                    ),
                  ),
                  SizedBox(width: context.s(14)),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        text,
                        style: AppText.title(
                          context.s(34),
                          color: AppColors.warmWhite,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _participants(BuildContext context) {
    _startParticipants();
    final late = _pStep >= 4;
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedOpacity(
          duration: const Duration(milliseconds: 900),
          opacity: late ? 0 : 1,
          child: const Stack(
            fit: StackFit.expand,
            children: [
              Confetti(),
              FloatingArt(art: Art.heart, count: 14),
              FloatingArt(art: Art.star, count: 8),
            ],
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 900),
          color: Colors.black.withValues(alpha: late ? 0.35 : 0),
        ),
        Column(
          children: [
            SizedBox(
              height: context.s(90),
              child: Center(
                child: BigPop(S.perfect, size: 56, color: AppColors.green),
              ),
            ),
            _checkRow(context, '👧', S.agustinaHere, _pStep >= 1),
            _checkRow(context, '👩', S.momAlso, _pStep >= 2),
            Expanded(
              child: _pStep < 3
                  ? const SizedBox.shrink()
                  : late
                  ? Narrator(
                      key: const ValueKey('p-late'),
                      lines: [...S.almost, ...S.missing],
                      size: 34,
                      onDone: () => setState(() => _pButton = true),
                    )
                  : Narrator(
                      key: const ValueKey('p-all'),
                      lines: S.allHere,
                      size: 34,
                      holdAtEnd: true,
                      onDone: () {
                        AudioService.instance.sfx(Sfx.whoosh, volume: 0.6);
                        setState(() => _pStep = 4);
                      },
                    ),
            ),
            SizedBox(
              height: context.s(110),
              child: _pButton
                  ? DelayedReveal(
                      child: BounceButton(
                        label: S.locateGift,
                        color: AppColors.red,
                        fontSize: 32,
                        minWidth: 360,
                        onTap: () => widget.controller.advance(
                          AdventureStage.momDetector,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_phase) {
      MomPhase.intro => _intro(context),
      MomPhase.counting => _counting(context),
      MomPhase.flood => _flood(context),
      MomPhase.prepare => _prepare(context),
      MomPhase.listening => _listening(context),
      MomPhase.searching => _searching(context),
      MomPhase.callMom => _callMom(context),
      MomPhase.momScan => _momScan(context),
      MomPhase.participants => _participants(context),
      MomPhase.fallback => _fallback(context),
    };
    final flooding =
        _phase == MomPhase.flood || (_phase == MomPhase.counting && _counted);
    return SceneBackground(
      style: BgStyle.scanner,
      snow: _phase == MomPhase.participants,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (flooding) MomWordsFlood(maxWords: 30, exit: _exit),
          SafeArea(
            child: Padding(padding: EdgeInsets.all(context.s(28)), child: body),
          ),
          if (kDebugMode && _phase == MomPhase.listening)
            Positioned(
              left: 8,
              bottom: 8,
              child: ValueListenableBuilder<String>(
                valueListenable: DevHooks.micInfo,
                builder: (_, v, _) => Text(
                  v,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
