import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/art/art.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/responsive.dart';

String formatClock(int secs) =>
    '00:${secs.clamp(0, 99).toString().padLeft(2, '0')}';

/// Barra superior: puntuación, objetivo, tiempo, progreso y pausa.
class GameHud extends StatelessWidget {
  const GameHud({
    super.key,
    required this.score,
    required this.secs,
    required this.target,
    required this.onPause,
  });

  final ValueListenable<int> score;
  final ValueListenable<int> secs;
  final int target;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final fs = context.s(26);
    return Container(
      margin: EdgeInsets.fromLTRB(
        context.s(70),
        context.s(8),
        context.s(70),
        0,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: context.s(18),
        vertical: context.s(6),
      ),
      decoration: BoxDecoration(
        color: AppColors.night.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(context.s(24)),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          ArtIcon(Art.star, size: fs * 1.3),
          SizedBox(width: context.s(8)),
          ValueListenableBuilder<int>(
            valueListenable: score,
            builder: (_, v, _) => Text(
              '$v / $target',
              style: AppText.title(fs, color: AppColors.gold),
            ),
          ),
          SizedBox(width: context.s(18)),
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: score,
              builder: (_, v, _) {
                final p = (v / target).clamp(0.0, 1.0);
                return ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    children: [
                      Container(
                        height: context.s(16),
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                      FractionallySizedBox(
                        widthFactor: p,
                        child: Container(
                          height: context.s(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.green,
                                p >= 1 ? AppColors.gold : AppColors.ice,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          SizedBox(width: context.s(18)),
          Text('⏱', style: TextStyle(fontSize: fs)),
          SizedBox(width: context.s(6)),
          ValueListenableBuilder<int>(
            valueListenable: secs,
            builder: (_, v, _) => Text(
              formatClock(v),
              style: AppText.title(
                fs,
                color: v <= 10 ? AppColors.red : AppColors.warmWhite,
              ),
            ),
          ),
          SizedBox(width: context.s(14)),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onPause,
            child: Container(
              width: context.s(46),
              height: context.s(46),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              child: Icon(
                Icons.pause_rounded,
                color: Colors.white,
                size: context.s(30),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
