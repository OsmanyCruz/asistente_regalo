import 'package:flutter/material.dart';

import '../../core/constants/app_config.dart';
import '../adventure/adventure_controller.dart';
import '../../core/services/voice_detector.dart';
import 'dev_hooks.dart';

/// Botón (solo debug) que abre el panel de pruebas.
class DebugButton extends StatelessWidget {
  const DebugButton({super.key, required this.controller});
  final AdventureController controller;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => showDialog<void>(
      context: context,
      builder: (_) => DebugPanel(controller: controller),
    ),
    child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.black.withValues(alpha: 0.35),
      ),
      child: const Icon(
        Icons.bug_report_rounded,
        color: Colors.white54,
        size: 24,
      ),
    ),
  );
}

/// Herramientas de desarrollo: saltos, reinicios y ajuste de parámetros.
/// Nunca se muestra en release (el botón solo se añade con kDebugMode).
class DebugPanel extends StatefulWidget {
  const DebugPanel({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends State<DebugPanel> {
  AdventureController get c => widget.controller;
  GameConfig get g => GameConfig.live;

  Widget _slider(
    String label,
    double v,
    double min,
    double max,
    ValueChanged<double> on,
  ) => Row(
    children: [
      SizedBox(width: 190, child: Text('$label: ${v.toStringAsFixed(2)}')),
      Expanded(
        child: Slider(
          value: v.clamp(min, max).toDouble(),
          min: min,
          max: max,
          onChanged: (x) => setState(() => on(x)),
        ),
      ),
    ],
  );

  void _jump(
    AdventureStage st, {
    String? mom,
    String? identity,
    String? challenge,
    String? game,
    String? mission,
    String? location,
  }) {
    Navigator.pop(context);
    DevHooks.challengePhase = challenge;
    DevHooks.gamePhase = game;
    DevHooks.momPhase = mom;
    DevHooks.identityPhase = identity;
    DevHooks.missionStart = mission;
    DevHooks.locationPhase = location;
    c.goTo(st);
    c.reloadScene();
  }

  Widget _shortcuts() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Accesos directos:'),
      Wrap(
        spacing: 6,
        children: [
          ActionChip(
            label: const Text('CAPTCHA'),
            onPressed: () => _jump(AdventureStage.familyCaptcha),
          ),
          ActionChip(
            label: const Text('Desafío videojuegos'),
            onPressed: () => _jump(AdventureStage.gameChallenge),
          ),
          ActionChip(
            label: const Text('Reto: «¡YA SÉ!»'),
            onPressed: () =>
                _jump(AdventureStage.gameChallenge, challenge: 'idea'),
          ),
          ActionChip(
            label: const Text('Victoria Nutella'),
            onPressed: () => _jump(AdventureStage.gameResult, game: 'win'),
          ),
          ActionChip(
            label: const Text('Giro identidad'),
            onPressed: () => _jump(AdventureStage.gameResult, game: 'twist'),
          ),
          ActionChip(
            label: const Text('Intro identidad'),
            onPressed: () => _jump(AdventureStage.fingerprintScanner),
          ),
          ActionChip(
            label: const Text('Escáner Agustina'),
            onPressed: () =>
                _jump(AdventureStage.fingerprintScanner, identity: 'scan'),
          ),
          for (final e in const {
            'Intro mamá': 'intro',
            'Contador mamá': 'counting',
            'Invasión MAMÁ': 'flood',
            'Detector sonido': 'prepare',
            'Confirmación mamá': 'callMom',
            'Participantes': 'participants',
            'Escáner mamá': 'momScan',
          }.entries)
            ActionChip(
              label: Text(e.key),
              onPressed: () => _jump(AdventureStage.momDetector, mom: e.value),
            ),
          ActionChip(
            label: const Text('Radar 1'),
            onPressed: () => _jump(AdventureStage.giftLocation),
          ),
          ActionChip(
            label: const Text('Ubicación bloqueada'),
            onPressed: () =>
                _jump(AdventureStage.giftLocation, location: 'error'),
          ),
          ActionChip(
            label: const Text('Carta de Santa'),
            onPressed: () => _jump(AdventureStage.santaLetter),
          ),
          ActionChip(
            label: const Text('Mapa de misiones'),
            onPressed: () =>
                _jump(AdventureStage.familyMissions, mission: 'map'),
          ),
          for (var i = 1; i <= 5; i++)
            ActionChip(
              label: Text('Misión $i'),
              onPressed: () =>
                  _jump(AdventureStage.familyMissions, mission: 'm$i'),
            ),
          for (final e in const {
            'Misión imposible': 'm6',
            'Revelación': 'm6reveal',
            'Error 404 cabello': 'm6analysis',
            'Peluquería': 'm6hair',
            'Mapa completo': 'all',
          }.entries)
            ActionChip(
              label: Text(e.key),
              onPressed: () =>
                  _jump(AdventureStage.familyMissions, mission: e.value),
            ),
          ActionChip(
            label: const Text('Radar definitivo'),
            onPressed: () => _jump(AdventureStage.finalLocation),
          ),
          ActionChip(
            label: const Text('Completar misión activa'),
            onPressed: () {
              final m = DevHooks.missions;
              final i = m?.activeIndex;
              if (m != null && i != null) m.debugComplete(i);
            },
          ),
          ActionChip(
            label: const Text('Reiniciar misiones'),
            onPressed: () => DevHooks.missions?.reset(),
          ),
          ActionChip(
            label: const Text('Adelantar temporizador'),
            onPressed: () => DevHooks.skipTimer.value++,
          ),
          ActionChip(
            label: const Text('Ganar cachipún'),
            onPressed: () => DevHooks.rpsWin.value++,
          ),
          ActionChip(
            label: const Text('Desenlace final'),
            onPressed: () => _jump(AdventureStage.emotionalMessage),
          ),
          ActionChip(
            label: const Text('Intro Nutella'),
            onPressed: () => _jump(AdventureStage.gameIntroduction),
          ),
          ActionChip(
            label: const Text('Completar escáner'),
            onPressed: () => DevHooks.completeScan.value++,
          ),
        ],
      ),
      const SizedBox(height: 6),
      const Text('Micrófono simulado:'),
      Wrap(
        spacing: 6,
        children: [
          for (final m in const [
            null,
            'voice',
            'silence',
            'low',
            'denied',
            'unavailable',
          ])
            ChoiceChip(
              label: Text(m ?? 'real'),
              selected: DevHooks.micMode.value == m,
              onSelected: (_) => setState(() => DevHooks.micMode.value = m),
            ),
        ],
      ),
      _slider(
        'Sensibilidad voz (dB)',
        MicConfig.voiceAboveNoiseDb,
        4,
        25,
        (v) => MicConfig.voiceAboveNoiseDb = v,
      ),
      _slider(
        'Voz baja (dB)',
        MicConfig.lowAboveNoiseDb,
        2,
        12,
        (v) => MicConfig.lowAboveNoiseDb = v,
      ),
      _slider(
        'Voz sostenida (ms)',
        MicConfig.sustainMs.toDouble(),
        200,
        1500,
        (v) => MicConfig.sustainMs = v.round(),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Panel de pruebas (solo debug)'),
    content: SizedBox(
      width: 640,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Saltar a:'),
            Wrap(
              spacing: 6,
              children: [
                for (final s in AdventureStage.values)
                  ActionChip(
                    label: Text(s.name),
                    onPressed: () {
                      Navigator.pop(context);
                      c.goTo(s);
                      c.reloadScene();
                    },
                  ),
              ],
            ),
            const Divider(),
            _shortcuts(),
            const Divider(),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    c.reloadScene();
                  },
                  child: const Text('Reiniciar dinámica'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    c.restart();
                  },
                  child: const Text('Reiniciar experiencia'),
                ),
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    DevHooks.gameResult.value = 'win';
                  },
                  child: const Text('Simular victoria'),
                ),
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    DevHooks.gameResult.value = 'lose';
                  },
                  child: const Text('Simular derrota'),
                ),
              ],
            ),
            SwitchListTile(
              title: const Text('Simular recursos faltantes (fotos/audio)'),
              value: DevConfig.simulateMissingAssets,
              onChanged: (v) =>
                  setState(() => DevConfig.simulateMissingAssets = v),
            ),
            const Divider(),
            _slider(
              'Vel. animaciones',
              DevConfig.animSpeed,
              0.5,
              5,
              (v) => DevConfig.animSpeed = v,
            ),
            _slider(
              'Vel. diálogos',
              DevConfig.dialogueSpeed,
              0.5,
              5,
              (v) => DevConfig.dialogueSpeed = v,
            ),
            _slider(
              'Duración juego (s)',
              g.duration,
              15,
              90,
              (v) => g.duration = v.roundToDouble(),
            ),
            _slider(
              'Puntos objetivo',
              g.target.toDouble(),
              20,
              400,
              (v) => g.target = v.round(),
            ),
            _slider('Vel. caída', g.fallSpeed, 0.5, 2, (v) => g.fallSpeed = v),
            _slider(
              'Prob. positivos fase 2',
              g.p2Positive,
              0.3,
              1,
              (v) => g.p2Positive = v,
            ),
            _slider(
              'Prob. positivos fase 1',
              g.p1Positive,
              0.3,
              1,
              (v) => g.p1Positive = v,
            ),
            _slider(
              'Escapes botón fugitivo',
              AppConfig.runawayEscapes.toDouble(),
              0,
              10,
              (v) => AppConfig.runawayEscapes = v.round(),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cerrar'),
      ),
    ],
  );
}
