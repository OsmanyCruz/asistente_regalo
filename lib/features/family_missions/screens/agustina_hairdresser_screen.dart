import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/art/art.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/responsive.dart';
import '../../../core/widgets/animated_button.dart';
import '../../../core/widgets/animated_dialogue.dart';
import '../../../core/widgets/effects.dart';
import '../config/family_missions_strings.dart';
import '../widgets/mission_avatar.dart';

/// Peluquería Agustina: espejo con luces, ficha del cliente que se llena
/// poco a poco y las instrucciones. Solo pide usar las manos.
class AgustinaHairdresserScreen extends StatefulWidget {
  const AgustinaHairdresserScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<AgustinaHairdresserScreen> createState() =>
      _AgustinaHairdresserScreenState();
}

class _AgustinaHairdresserScreenState extends State<AgustinaHairdresserScreen> {
  int _rows = 0;
  bool _lines = false;
  bool _ready = false;
  bool _pressed = false;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    AudioService.instance.sfx(Sfx.magic);
    for (var i = 1; i <= M.card.length; i++) {
      _timers.add(
        Timer(DevConfig.dur(700 * i), () {
          if (!mounted) return;
          AudioService.instance.sfx(Sfx.select, volume: 0.5);
          setState(() => _rows = i);
        }),
      );
    }
    _timers.add(
      Timer(DevConfig.dur(700 * M.card.length + 500), () {
        if (mounted) setState(() => _lines = true);
      }),
    );
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  Widget _mirror(BuildContext context) {
    final s = context.s(context.isPortrait ? 210 : 280);
    return Container(
      width: s,
      height: s * 1.25,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(s),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFBFE9FF), Color(0xFF6A5ACD)],
        ),
        border: Border.all(color: AppColors.gold, width: 8),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.5),
            blurRadius: 30,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          MissionAvatar(size: s * 0.7, bald: true, ring: Colors.transparent),
          Positioned(
            top: 14,
            left: 14,
            child: ArtIcon(Art.star, size: s * 0.18),
          ),
          Positioned(
            top: 14,
            right: 14,
            child: ArtIcon(Art.star, size: s * 0.18),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context) => GlassPanel(
    color: AppColors.deepBlue,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < M.card.length; i++)
          AnimatedOpacity(
            duration: const Duration(milliseconds: 350),
            opacity: i < _rows ? 1 : 0,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: context.s(4)),
              child: i == 3
                  ? _difficulty(context)
                  : Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${M.card[i].$1}: ',
                            style: AppText.title(
                              context.s(26),
                              color: AppColors.gold,
                            ),
                          ),
                          TextSpan(
                            text: M.card[i].$2,
                            style: AppText.title(
                              context.s(26),
                              color: AppColors.warmWhite,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
      ],
    ),
  );

  Widget _difficulty(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        '${M.card[3].$1}: ',
        style: AppText.title(context.s(26), color: AppColors.gold),
      ),
      for (var k = 0; k < 5; k++)
        Padding(
          padding: const EdgeInsets.only(right: 3),
          child: ArtIcon(Art.star, size: context.s(30)),
        ),
      SizedBox(width: context.s(8)),
      Text(
        M.card[3].$2,
        style: AppText.title(context.s(26), color: AppColors.red),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final portrait = context.isPortrait;
    final top = Flex(
      direction: portrait ? Axis.vertical : Axis.horizontal,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(child: FittedBox(child: _mirror(context))),
        SizedBox(width: context.s(30), height: context.s(10)),
        Flexible(
          flex: 2,
          child: FittedBox(fit: BoxFit.scaleDown, child: _card(context)),
        ),
      ],
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        const FloatingArt(art: Art.star, count: 8),
        Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                M.salon,
                style: AppText.title(context.s(44), color: AppColors.gold),
              ),
            ),
            Expanded(flex: 5, child: top),
            Expanded(
              flex: _lines ? 4 : 1,
              child: _lines
                  ? Narrator(
                      key: const ValueKey('salon'),
                      lines: M.salonLines,
                      merge: false,
                      size: 34,
                      onDone: () => setState(() => _ready = true),
                    )
                  : const SizedBox.shrink(),
            ),
            SizedBox(
              height: context.s(100),
              child: _ready
                  ? DelayedReveal(
                      child: BounceButton(
                        label: M.salonDone,
                        color: AppColors.green,
                        fontSize: 30,
                        minWidth: 360,
                        onTap: () {
                          if (_pressed) return;
                          _pressed = true;
                          widget.onDone();
                        },
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}
