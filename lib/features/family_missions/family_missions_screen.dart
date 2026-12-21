import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_config.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/widgets/animated_dialogue.dart';
import '../adventure/adventure_controller.dart';
import '../debug/dev_hooks.dart';
import 'config/family_missions_strings.dart';
import 'family_missions_controller.dart';
import 'models/mission_status.dart';
import 'screens/bite_mission_screen.dart';
import 'screens/dance_mission_screen.dart';
import 'screens/hug_mission_screen.dart';
import 'screens/impossible_mission_screen.dart';
import 'screens/kiss_mission_screen.dart';
import 'screens/rps_mission_screen.dart';
import 'widgets/mission_continue.dart';
import 'widgets/mission_map.dart';
import 'widgets/mission_scene.dart';

/// Escena única de las misiones: mapa + la misión abierta en cada momento.
class FamilyMissionsScreen extends StatefulWidget {
  const FamilyMissionsScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<FamilyMissionsScreen> createState() => _FamilyMissionsScreenState();
}

class _FamilyMissionsScreenState extends State<FamilyMissionsScreen> {
  final FamilyMissionsController _missions = FamilyMissionsController();
  int? _open;
  ImpossiblePhase _m6Phase = ImpossiblePhase.warning;
  String? _banner;
  bool _celebrate = false;
  bool _advanced = false;
  bool _briefing = true;
  bool _briefReady = false;
  bool _allDoneReady = false;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    _keepAwake(true);
    if (kDebugMode) DevHooks.missions = _missions;
    _applyDebugStart();
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _keepAwake(false);
    if (DevHooks.missions == _missions) DevHooks.missions = null;
    _missions.dispose();
    super.dispose();
  }

  /// Pantalla encendida durante las misiones físicas, si la plataforma lo
  /// permite (no necesita permisos). Cualquier fallo se ignora.
  Future<void> _keepAwake(bool on) async {
    if (kIsWeb && !on) return;
    try {
      if (on) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {}
  }

  void _applyDebugStart() {
    final s = DevHooks.missionStart;
    DevHooks.missionStart = null;
    if (s != null) _briefing = false;
    if (s == null || s == 'map') return;
    if (s == 'all') {
      _missions.debugCompleteAll();
      _timers.add(Timer(const Duration(milliseconds: 300), _finishAll));
      return;
    }
    final m = RegExp(r'^m(\d)').firstMatch(s);
    if (m == null) return;
    final n = int.parse(m.group(1)!) - 1;
    _missions.debugMakeAvailable(n);
    _missions.open(n);
    _open = n;
    if (n == 5) {
      _m6Phase = switch (s) {
        'm6reveal' => ImpossiblePhase.reveal,
        'm6analysis' => ImpossiblePhase.shock,
        'm6hair' => ImpossiblePhase.salon,
        _ => ImpossiblePhase.warning,
      };
    }
  }

  void _after(int ms, VoidCallback f) => _timers.add(
    Timer(DevConfig.dur(ms), () {
      if (mounted) f();
    }),
  );

  void _openMission(int i) {
    if (_open != null) return;
    if (!_missions.open(i)) return;
    setState(() => _open = i);
  }

  void _completed(int i) {
    if (_open != i) return; // una confirmación solo cuenta una vez
    _missions.complete(i);
    AudioService.instance.sfx(Sfx.star);
    setState(() => _open = null);
    if (_missions.allCompleted) {
      _finishAll();
    } else if (i == 4) {
      setState(() => _banner = M.lastUnlocked);
      AudioService.instance.sfx(Sfx.magic);
      _after(2800, () => setState(() => _banner = null));
    }
  }

  void _finishAll() {
    if (_advanced) return;
    setState(() => _celebrate = true);
    final a = AudioService.instance;
    a.sfx(Sfx.victory);
    a.sfx(Sfx.confetti);
    _after(2500, () => setState(() => _banner = M.allDone[0]));
    _after(5500, () => setState(() => _banner = M.allDone[1]));
    _after(7000, () => setState(() => _allDoneReady = true));
  }

  void _goFinalRadar() {
    if (_advanced) return;
    _advanced = true;
    widget.controller.advance(AdventureStage.familyMissions);
  }

  Widget _mission(int i) {
    void done() => _completed(i);
    return switch (i) {
      0 => KissMissionScreen(onComplete: done),
      1 => HugMissionScreen(onComplete: done),
      2 => DanceMissionScreen(onComplete: done),
      3 => BiteMissionScreen(onComplete: done),
      4 => RpsMissionScreen(onComplete: done),
      _ => ImpossibleMissionScreen(onComplete: done, initial: _m6Phase),
    };
  }

  /// Antes de la primera misión: se explica que cada una necesita la
  /// confirmación de un familiar.
  Widget _briefingView(BuildContext context) => MissionScene(
    child: Column(
      children: [
        Expanded(
          child: Narrator(
            key: const ValueKey('briefing'),
            lines: M.briefing,
            size: 40,
            onDone: () => setState(() => _briefReady = true),
          ),
        ),
        SizedBox(
          height: 120,
          child: _briefReady
              ? DelayedReveal(
                  child: BounceButton(
                    label: M.briefingButton,
                    color: AppColors.green,
                    fontSize: 32,
                    minWidth: 340,
                    onTap: () {
                      if (!_briefing) return;
                      setState(() => _briefing = false);
                    },
                  ),
                )
              : null,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_briefing) return _briefingView(context);
    if (_open != null) return _mission(_open!);
    return MissionScene(
      child: ListenableBuilder(
        listenable: _missions,
        builder: (context, _) => Stack(
          fit: StackFit.expand,
          children: [
            MissionMap(
              controller: _missions,
              onOpen: _openMission,
              banner: _banner,
              celebrate: _celebrate,
            ),
            if (_allDoneReady)
              Align(
                alignment: Alignment.bottomCenter,
                child: ContinueButton(delayMs: 0, onTap: _goFinalRadar),
              ),
          ],
        ),
      ),
    );
  }
}

/// Estado visible desde pruebas.
@visibleForTesting
bool isCompleted(FamilyMissionsController c, int i) =>
    c.statusOf(i) == MissionStatus.completed;
