import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/responsive.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../finale/animated_radar.dart';
import '../config/family_missions_strings.dart';
import '../widgets/mission_avatar.dart';
import '../widgets/mission_continue.dart';

/// Falso análisis capilar (rama «¡PERO SI ES CALVO!»): radar, lupa, líneas de
/// escaneo y barra de progreso. Termina en «ERROR 404». No usa la cámara.
class HairAnalysisScreen extends StatefulWidget {
  const HairAnalysisScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<HairAnalysisScreen> createState() => _HairAnalysisScreenState();
}

class _HairAnalysisScreenState extends State<HairAnalysisScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();
  int _step = 0;
  bool _error = false;
  bool _ready = false;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    AudioService.instance.sfx(Sfx.scanner);
    for (var i = 1; i < M.m6Search.length; i++) {
      _after(1700 * i, () {
        AudioService.instance.sfx(Sfx.scanner, volume: 0.7);
        setState(() => _step = i);
      });
    }
    _after(1700 * M.m6Search.length, () {
      AudioService.instance.sfx(Sfx.alert);
      setState(() => _error = true);
    });
    _after(
      1700 * M.m6Search.length + 1800,
      () => setState(() => _ready = true),
    );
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
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final portrait = context.isPortrait;
    final progress = _error ? 1.0 : (_step + 0.5) / M.m6Search.length;
    final head = SizedBox(
      width: context.s(portrait ? 230 : 300),
      height: context.s(portrait ? 230 : 300),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(
            child: Opacity(opacity: 0.55, child: AnimatedRadar(found: false)),
          ),
          Transform.scale(
            scale: 1 + 0.12 * _step,
            child: MissionAvatar(
              size: context.s(portrait ? 150 : 200),
              bald: true,
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) => Align(
                alignment: Alignment(0, -1 + 2 * _c.value),
                child: Container(
                  height: 4,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: AppColors.green.withValues(alpha: 0.85),
                ),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _c,
            builder: (_, _) => Transform.translate(
              offset: Offset(
                math.sin(_c.value * 2 * math.pi) * 40,
                math.cos(_c.value * 2 * math.pi) * 25,
              ),
              child: const Text('🔍', style: TextStyle(fontSize: 70)),
            ),
          ),
        ],
      ),
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _error
              ? BigPop(
                  M.m6Error,
                  key: const ValueKey('err'),
                  size: portrait ? 36 : 46,
                  color: AppColors.red,
                )
              : Text(
                  M.m6Search[_step],
                  key: ValueKey(_step),
                  textAlign: TextAlign.center,
                  style: AppText.title(
                    context.s(portrait ? 30 : 40),
                    color: AppColors.warmWhite,
                  ),
                ),
        ),
        SizedBox(height: context.s(16)),
        if (_ready)
          ContinueButton(onTap: widget.onDone, delayMs: 0)
        else
          SizedBox(
            width: context.s(420),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: context.s(18),
                backgroundColor: Colors.black45,
                color: _error ? AppColors.red : AppColors.green,
              ),
            ),
          ),
      ],
    );
    return Center(
      child: Flex(
        direction: portrait ? Axis.vertical : Axis.horizontal,
        mainAxisSize: MainAxisSize.min,
        children: [
          head,
          SizedBox(width: context.s(40), height: context.s(20)),
          Flexible(child: text),
        ],
      ),
    );
  }
}
