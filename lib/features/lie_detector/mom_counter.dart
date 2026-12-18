import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_config.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/responsive.dart';

String formatCount(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Contador digital que acelera hasta [target].
class MomCounter extends StatefulWidget {
  const MomCounter({
    super.key,
    this.target = 9847,
    this.durationMs = 3600,
    required this.onDone,
  });
  final int target;
  final int durationMs;
  final VoidCallback onDone;

  @override
  State<MomCounter> createState() => _MomCounterState();
}

class _MomCounterState extends State<MomCounter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: DevConfig.dur(widget.durationMs),
  );
  Timer? _tick;
  int _lastTickMs = 0;

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
    _tick = Timer.periodic(const Duration(milliseconds: 60), (_) {
      if (!mounted || AppPause.paused) return;
      final gap = (240 - 190 * _c.value).round();
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - _lastTickMs >= gap) {
        _lastTickMs = now;
        AudioService.instance.sfx(Sfx.counter, volume: 0.5);
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) {
      final v = (Curves.easeInQuart.transform(_c.value) * widget.target)
          .round();
      final heat = _c.value;
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.s(44),
          vertical: context.s(18),
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF05122B),
          borderRadius: BorderRadius.circular(context.s(26)),
          border: Border.all(
            color: Color.lerp(AppColors.green, AppColors.red, heat)!,
            width: 4,
          ),
          boxShadow: [
            BoxShadow(
              color: Color.lerp(
                AppColors.green,
                AppColors.red,
                heat,
              )!.withValues(alpha: 0.5),
              blurRadius: 30,
            ),
          ],
        ),
        child: Text(
          formatCount(v),
          style: AppText.title(
            context.s(120),
            color: Color.lerp(AppColors.green, AppColors.gold, heat)!,
          ),
        ),
      );
    },
  );
}

/// Palabras «mamá» que invaden la pantalla (máximo [maxWords] a la vez).
class MomWordsFlood extends StatefulWidget {
  const MomWordsFlood({super.key, this.maxWords = 34, required this.exit});
  final int maxWords;

  /// 0 → 1 al desaparecer.
  final Animation<double> exit;

  @override
  State<MomWordsFlood> createState() => _MomWordsFloodState();
}

class _Word {
  _Word(this.text, this.x, this.y, this.size, this.rot, this.color);
  final String text;
  final double x, y, size, rot;
  final Color color;
}

class _MomWordsFloodState extends State<MomWordsFlood> {
  final math.Random _r = math.Random(7);
  final List<_Word> _words = [];
  Timer? _timer;

  static const _cols = [
    AppColors.pink,
    AppColors.gold,
    AppColors.ice,
    AppColors.lilac,
    AppColors.green,
    AppColors.red,
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(DevConfig.dur(130), (t) {
      if (!mounted || AppPause.paused) return;
      if (_words.length >= widget.maxWords) {
        t.cancel();
        return;
      }
      final i = _words.length;
      final sizeIdx = (i * 4 / widget.maxWords).floor().clamp(0, 3);
      _words.add(
        _Word(
          S.momWords[sizeIdx],
          _r.nextDouble(),
          _r.nextDouble(),
          0.7 + _r.nextDouble() * 0.9 + sizeIdx * 0.18,
          (_r.nextDouble() - 0.5) * 0.9,
          _cols[_r.nextInt(_cols.length)],
        ),
      );
      AudioService.instance.sfx(Sfx.bounce, volume: 0.25);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, box) => AnimatedBuilder(
        animation: widget.exit,
        builder: (_, _) {
          final e = Curves.easeInBack.transform(widget.exit.value.clamp(0, 1));
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final w in _words)
                Positioned(
                  left: w.x * box.maxWidth * 0.8,
                  top: w.y * box.maxHeight * 0.85,
                  child: Transform.translate(
                    offset: Offset(0, -e * box.maxHeight * 1.2),
                    child: Transform.rotate(
                      angle: w.rot + e * 3,
                      child: Transform.scale(
                        scale: (1 - e).clamp(0, 1).toDouble(),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.elasticOut,
                          builder: (_, v, child) =>
                              Transform.scale(scale: v, child: child),
                          child: Text(
                            w.text,
                            style: AppText.title(
                              context.s(34) * w.size,
                              color: w.color,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
