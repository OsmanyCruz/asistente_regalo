import 'dart:async';

import '../widgets/mission_continue.dart';

import 'package:flutter/material.dart';

import '../../../core/art/art.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/animated_button.dart';
import '../../../core/widgets/animated_dialogue.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/effects.dart';
import '../../../core/widgets/scene_background.dart';
import '../config/family_missions_strings.dart';
import '../widgets/mission_celebration.dart';
import '../widgets/mission_confirmation.dart';
import '../widgets/mission_countdown.dart';
import '../widgets/mission_scene.dart';
import 'agustina_hairdresser_screen.dart';
import 'hair_analysis_screen.dart';

/// Fases de la última misión.
enum ImpossiblePhase {
  warning,
  suspense,
  imagination,
  last,
  countdown,
  reveal,
  shock,
  analysis,
  after,
  salon,
  confirm,
}

/// Misión 6. Hasta la revelación no aparece nada relacionado con el pelo,
/// peines, tijeras ni con Osmany. Las dos respuestas funcionan: «calvo» pasa
/// por el falso análisis (ERROR 404) y «aceptada» va directo a la peluquería.
class ImpossibleMissionScreen extends StatefulWidget {
  const ImpossibleMissionScreen({
    super.key,
    required this.onComplete,
    this.initial = ImpossiblePhase.warning,
  });
  final VoidCallback onComplete;
  final ImpossiblePhase initial;

  @override
  State<ImpossibleMissionScreen> createState() =>
      _ImpossibleMissionScreenState();
}

class _ImpossibleMissionScreenState extends State<ImpossibleMissionScreen> {
  late ImpossiblePhase _p = widget.initial;
  bool _ready = false;
  bool _chosen = false;
  bool _ducked = false;
  int _perfect = 0; // 0 nada, 1 buscando, 2 perfecto
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    _enter(_p);
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    if (_ducked) AudioService.instance.duck(1);
    super.dispose();
  }

  void _after(int ms, VoidCallback f) => _timers.add(
    Timer(DevConfig.dur(ms), () {
      if (mounted) f();
    }),
  );

  void _go(ImpossiblePhase p) {
    setState(() {
      _p = p;
      _ready = false;
    });
    _enter(p);
  }

  void _enter(ImpossiblePhase p) {
    final a = AudioService.instance;
    switch (p) {
      case ImpossiblePhase.imagination:
        a.sfx(Sfx.heartbeat);
        _after(1500, () => a.sfx(Sfx.counter));
      case ImpossiblePhase.last:
        break;
      case ImpossiblePhase.reveal:
        a.duck(0.2);
        _ducked = true;
        a.sfx(Sfx.bounce);
        a.sfx(Sfx.confetti, volume: 0.9);
      case ImpossiblePhase.shock:
        a.sfx(Sfx.alert, volume: 0.8);
      case ImpossiblePhase.salon:
        a.duck(1);
        _ducked = false;
      default:
    }
  }

  void _choose(bool bald) {
    if (_chosen) return;
    _chosen = true;
    AudioService.instance.sfx(Sfx.select);
    _go(bald ? ImpossiblePhase.shock : ImpossiblePhase.salon);
  }

  void _confirmDone() {
    // «Analizando resultado…» → «PEINADO PERFECTO»
    setState(() => _perfect = 1);
  }

  Widget _text(
    List<String> lines, {
    required VoidCallback onDone,
    double size = 40,
    bool hold = true,
    ValueChanged<int>? onLine,
  }) => Narrator(
    key: ValueKey('${_p.name}-${lines.first}'),
    lines: lines,
    holdAtEnd: hold,
    size: size,
    onLine: onLine,
    onDone: onDone,
  );

  Widget _button(String label, Color color, VoidCallback onTap) =>
      DelayedReveal(
        child: BounceButton(
          label: label,
          color: color,
          fontSize: 32,
          minWidth: 380,
          onTap: onTap,
        ),
      );

  Widget _withButton(
    List<String> lines,
    String label,
    Color color,
    VoidCallback onTap, {
    ValueChanged<int>? onLine,
  }) => Column(
    children: [
      Expanded(
        child: _text(
          lines,
          onLine: onLine,
          hold: false,
          onDone: () => setState(() => _ready = true),
        ),
      ),
      SizedBox(
        height: 120,
        child: _ready ? _button(label, color, onTap) : null,
      ),
    ],
  );

  Widget _reveal() => Column(
    children: [
      Expanded(
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: BigPop(M.m6Reveal, size: 90),
          ),
        ),
      ),
      DelayedReveal(
        delay: const Duration(milliseconds: 900),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 24,
          runSpacing: 14,
          children: [
            BounceButton(
              label: M.m6Bald,
              color: AppColors.magic,
              fontSize: 28,
              minWidth: 360,
              onTap: () => _choose(true),
            ),
            BounceButton(
              label: M.m6Accept,
              color: AppColors.green,
              fontSize: 28,
              minWidth: 360,
              onTap: () => _choose(false),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
    ],
  );

  Widget _confirm() {
    if (_perfect == 0) {
      return MissionConfirmation(
        prompt: M.m6Prompt,
        scanMessage: M.m6Scan,
        scanDone: M.m6ScanDone,
        color: AppColors.gold,
        onComplete: _confirmDone,
        successLines: const [],
      );
    }
    return _PerfectHair(onComplete: widget.onComplete);
  }

  @override
  Widget build(BuildContext context) {
    final dark = _p.index <= ImpossiblePhase.reveal.index;
    final body = switch (_p) {
      ImpossiblePhase.warning => _withButton(
        M.m6Warning,
        M.m6Ready,
        AppColors.red,
        () => _go(ImpossiblePhase.suspense),
        onLine: (i) => AudioService.instance.sfx(
          i == 0 ? Sfx.alert : Sfx.select,
          volume: 0.5,
        ),
      ),
      ImpossiblePhase.suspense => _text(
        M.m6Suspense,
        onLine: (_) => AudioService.instance.sfx(Sfx.heartbeat, volume: 0.6),
        onDone: () => _go(ImpossiblePhase.imagination),
      ),
      ImpossiblePhase.imagination => Column(
        children: [
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: BigPop(M.m6Imagination, size: 100),
              ),
            ),
          ),
          ContinueButton(
            key: const ValueKey('m6-imagination-btn'),
            delayMs: 2000,
            onTap: () => _go(ImpossiblePhase.last),
          ),
        ],
      ),
      ImpossiblePhase.last => Column(
        children: [
          Expanded(
            child: Center(
              child: Text(
                M.m6Last,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Fredoka',
                  fontSize: 54,
                  fontWeight: FontWeight.w700,
                  color: AppColors.warmWhite,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
          ContinueButton(
            key: const ValueKey('m6-last-btn'),
            delayMs: 1500,
            label: M.goButton,
            onTap: () => _go(ImpossiblePhase.countdown),
          ),
        ],
      ),
      ImpossiblePhase.countdown => MissionCountdown(
        key: const ValueKey('m6count'),
        steps: const ['3', '2', '1'],
        size: 260,
        color: AppColors.red,
        onDone: () => _go(ImpossiblePhase.reveal),
      ),
      ImpossiblePhase.reveal => _reveal(),
      ImpossiblePhase.shock => _text(
        M.m6Shock,
        onDone: () => _go(ImpossiblePhase.analysis),
      ),
      ImpossiblePhase.analysis => HairAnalysisScreen(
        onDone: () => _go(ImpossiblePhase.after),
      ),
      ImpossiblePhase.after => _withButton(
        M.m6After,
        M.m6Try,
        AppColors.green,
        () => _go(ImpossiblePhase.salon),
      ),
      ImpossiblePhase.salon => AgustinaHairdresserScreen(
        onDone: () => _go(ImpossiblePhase.confirm),
      ),
      ImpossiblePhase.confirm => _confirm(),
    };
    return MissionScene(
      style: dark ? BgStyle.alert : BgStyle.finale,
      snow: !dark,
      tint: dark ? const Color(0x55000010) : null,
      child: Stack(
        fit: StackFit.expand,
        children: [if (_p == ImpossiblePhase.reveal) const Confetti(), body],
      ),
    );
  }
}

/// «Analizando resultado…» → «PEINADO PERFECTO» → broma → fin de la misión.
class _PerfectHair extends StatefulWidget {
  const _PerfectHair({required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<_PerfectHair> createState() => _PerfectHairState();
}

class _PerfectHairState extends State<_PerfectHair> {
  int _i = 0;
  bool _perfect = false;
  bool _joke = false;
  bool _done = false;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    AudioService.instance.sfx(Sfx.scanner, volume: 0.6);
    for (var k = 1; k < M.m6Analysis.length; k++) {
      _after(1200 * k, () {
        AudioService.instance.sfx(Sfx.scanner, volume: 0.6);
        setState(() => _i = k);
      });
    }
    final t = 1200 * M.m6Analysis.length;
    _after(t, () {
      final a = AudioService.instance;
      a.sfx(Sfx.victory);
      a.sfx(Sfx.confetti);
      setState(() => _perfect = true);
    });
    _after(t + 1500, () => setState(() => _joke = true));
  }

  void _after(int ms, VoidCallback f) => _timers.add(
    Timer(DevConfig.dur(ms), () {
      if (mounted) f();
    }),
  );

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (_perfect)
        const MissionCelebration(arts: [Art.star, Art.trophy], confetti: true),
      Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_perfect)
              GlassPanel(
                key: ValueKey(_i),
                color: AppColors.magic,
                child: Text(
                  M.m6Analysis[_i],
                  style: const TextStyle(
                    fontFamily: 'Fredoka',
                    fontSize: 44,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warmWhite,
                    decoration: TextDecoration.none,
                  ),
                ),
              )
            else
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: BigPop(M.m6Perfect, size: 80),
                ),
              ),
            if (_joke) ...[
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text(
                  M.m6Success.first,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Fredoka',
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warmWhite,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
              ContinueButton(
                delayMs: 1500,
                onTap: () {
                  if (_done) return;
                  _done = true;
                  widget.onComplete();
                },
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
