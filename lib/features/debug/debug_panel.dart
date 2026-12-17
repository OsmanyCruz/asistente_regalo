import 'package:flutter/material.dart';

import '../../core/constants/app_config.dart';
import '../adventure/adventure_controller.dart';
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
