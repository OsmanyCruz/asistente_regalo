import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/responsive.dart';
import '../../../core/widgets/animated_button.dart';
import '../../../core/widgets/animated_dialogue.dart';

/// Presentación de una misión: ilustración propia a un lado y, al otro,
/// título, diálogo progresivo y botón principal (que aparece al terminar).
class MissionPresentation extends StatefulWidget {
  const MissionPresentation({
    super.key,
    required this.hero,
    required this.lines,
    required this.button,
    required this.onButton,
    this.label,
    this.title,
    this.buttonColor = AppColors.green,
    this.merge = true,
    this.textSize = 36,
    this.labelColor = AppColors.gold,
    this.onLine,
    this.holdAtEnd = false,
  });

  final Widget hero;
  final String? label;
  final String? title;
  final List<String> lines;
  final String button;
  final VoidCallback onButton;
  final Color buttonColor;
  final bool merge;
  final double textSize;
  final Color labelColor;
  final ValueChanged<int>? onLine;
  final bool holdAtEnd;

  @override
  State<MissionPresentation> createState() => _MissionPresentationState();
}

class _MissionPresentationState extends State<MissionPresentation> {
  bool _ready = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AdaptiveSplit(
      flex: const [4, 6],
      portraitFlex: const [3, 7],
      gap: context.s(20),
      first: Center(child: FittedBox(child: widget.hero)),
      second: Column(
        children: [
          if (widget.label != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.label!,
                style: AppText.title(context.s(52), color: widget.labelColor),
              ),
            ),
          if (widget.title != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.title!,
                textAlign: TextAlign.center,
                style: AppText.title(context.s(40), color: AppColors.warmWhite),
              ),
            ),
          Expanded(
            child: Narrator(
              key: ValueKey(widget.lines.join().hashCode),
              lines: widget.lines,
              size: widget.textSize,
              merge: widget.merge,
              onLine: widget.onLine,
              holdAtEnd: false,
              onDone: () => setState(() => _ready = true),
            ),
          ),
          SizedBox(
            height: context.s(110),
            child: _ready
                ? DelayedReveal(
                    child: BounceButton(
                      label: widget.button,
                      color: widget.buttonColor,
                      fontSize: 30,
                      minWidth: 360,
                      onTap: () {
                        if (_pressed) return;
                        _pressed = true;
                        widget.onButton();
                      },
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
