import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common_widgets.dart';

/// Cuenta atrás de preparación («3», «2», «1», texto final) con números
/// grandes. Se pausa si la app pasa a segundo plano.
class MissionCountdown extends StatefulWidget {
  const MissionCountdown({
    super.key,
    required this.steps,
    required this.onDone,
    this.stepMs = 900,
    this.color = AppColors.gold,
    this.size = 150,
    this.sfx = true,
  });

  final List<String> steps;
  final VoidCallback onDone;
  final int stepMs;
  final Color color;
  final double size;
  final bool sfx;

  @override
  State<MissionCountdown> createState() => _MissionCountdownState();
}

class _MissionCountdownState extends State<MissionCountdown> {
  int _i = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _show();
  }

  void _show() {
    if (widget.sfx) {
      AudioService.instance.sfx(
        _i < widget.steps.length - 1 ? Sfx.countdown : Sfx.magic,
      );
    }
    _t = Timer(DevConfig.dur(widget.stepMs), _next);
  }

  void _next() {
    if (!mounted) return;
    if (AppPause.paused) {
      _t = Timer(const Duration(milliseconds: 300), _next);
      return;
    }
    if (_i >= widget.steps.length - 1) {
      widget.onDone();
      return;
    }
    setState(() => _i++);
    _show();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: BigPop(
        widget.steps[_i],
        key: ValueKey('${widget.steps[_i]}-$_i'),
        size: widget.size,
        color: widget.color,
      ),
    ),
  );
}
