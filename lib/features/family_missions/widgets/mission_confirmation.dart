import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/art/art.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/responsive.dart';
import '../../../core/widgets/animated_dialogue.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../lie_detector/finger_scan.dart';
import '../config/family_missions_config.dart';
import '../config/family_missions_strings.dart';
import 'mission_celebration.dart';
import 'mission_continue.dart';

enum _P { lead, scan, analysis, success }

/// Confirmación familiar reutilizable: reutiliza el escáner de huella ficticio
/// (más corto) y termina con una breve celebración. Solo completa una vez.
class MissionConfirmation extends StatefulWidget {
  const MissionConfirmation({
    super.key,
    required this.prompt,
    required this.scanMessage,
    required this.scanDone,
    required this.onComplete,
    this.lead,
    this.analysis = const [],
    this.successBig,
    this.successLines = const [],
    this.color = AppColors.gold,
    this.arts = const [Art.heart, Art.star],
  });

  /// Texto de la huella: «Papá, coloca tu dedo aquí…».
  final String prompt;
  final String scanMessage;
  final String scanDone;
  final VoidCallback onComplete;

  /// Frase breve previa (p. ej. «JAJAJAJAJA 😂»).
  final String? lead;

  /// Análisis ficticio posterior al escaneo (una línea por segundo).
  final List<String> analysis;
  final String? successBig;
  final List<String> successLines;
  final Color color;
  final List<Art> arts;

  @override
  State<MissionConfirmation> createState() => _MissionConfirmationState();
}

class _MissionConfirmationState extends State<MissionConfirmation> {
  late _P _p = widget.lead != null ? _P.lead : _P.scan;
  int _line = 0;
  bool _completed = false;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    if (_p == _P.lead) {
      AudioService.instance.sfx(Sfx.bounce);
    }
  }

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

  void _scanDone() {
    if (_p != _P.scan) return;
    if (widget.analysis.isNotEmpty) {
      setState(() => _p = _P.analysis);
      _runAnalysis();
    } else {
      _success();
    }
  }

  void _runAnalysis() {
    AudioService.instance.sfx(Sfx.scanner, volume: 0.6);
    _after(1100, () {
      if (_line < widget.analysis.length - 1) {
        setState(() => _line++);
        _runAnalysis();
      } else {
        _success();
      }
    });
  }

  void _success() {
    final a = AudioService.instance;
    a.sfx(Sfx.victory, volume: 0.8);
    a.sfx(Sfx.confetti, volume: 0.6);
    setState(() => _p = _P.success);
  }

  void _finish() {
    if (_completed) return;
    _completed = true;
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    switch (_p) {
      case _P.lead:
        return Column(
          children: [
            Expanded(
              child: Center(
                child: BigPop(widget.lead!, size: 90, color: AppColors.gold),
              ),
            ),
            ContinueButton(
              delayMs: 1000,
              onTap: () => setState(() => _p = _P.scan),
            ),
          ],
        );
      case _P.scan:
        return FingerScanner(
          title: M.confirmTitle,
          instruction: widget.prompt,
          messages: [(1.0, widget.scanMessage)],
          doneText: widget.scanDone,
          lifted: M.lifted,
          color: widget.color,
          celebration: widget.arts,
          seconds: MissionConfig.scanSeconds,
          onComplete: _scanDone,
        );
      case _P.analysis:
        return Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: GlassPanel(
              key: ValueKey(_line),
              color: AppColors.magic,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  widget.analysis[_line],
                  style: TextStyle(
                    fontFamily: 'Fredoka',
                    fontSize: context.s(46),
                    fontWeight: FontWeight.w700,
                    color: AppColors.warmWhite,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
          ),
        );
      case _P.success:
        return Stack(
          fit: StackFit.expand,
          children: [
            MissionCelebration(arts: widget.arts, confetti: true),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.successBig != null)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: BigPop(
                        widget.successBig!,
                        size: 70,
                        color: AppColors.gold,
                      ),
                    ),
                  ),
                if (widget.successLines.isNotEmpty)
                  Flexible(
                    child: Narrator(
                      key: const ValueKey('conf-success'),
                      lines: widget.successLines,
                      size: 36,
                      holdAtEnd: true,
                      onDone: _finish,
                    ),
                  )
                else
                  ContinueButton(delayMs: 1800, onTap: _finish),
              ],
            ),
          ],
        );
    }
  }
}
