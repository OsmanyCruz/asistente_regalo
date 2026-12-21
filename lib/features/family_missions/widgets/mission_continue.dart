import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/responsive.dart';
import '../../../core/widgets/animated_button.dart';
import '../../../core/widgets/animated_dialogue.dart';
import '../config/family_missions_strings.dart';

/// Botón «SEGUIR» que aparece tras un momento de lectura. Ningún texto avanza
/// solo: siempre decide la persona. Solo reacciona a la primera pulsación.
class ContinueButton extends StatefulWidget {
  const ContinueButton({
    super.key,
    required this.onTap,
    this.delayMs = 1200,
    this.label = M.next,
    this.color = AppColors.green,
  });
  final VoidCallback onTap;
  final int delayMs;
  final String label;
  final Color color;

  @override
  State<ContinueButton> createState() => _ContinueButtonState();
}

class _ContinueButtonState extends State<ContinueButton> {
  bool _pressed = false;

  // Si Flutter reutiliza este botón en otra pantalla (misma posición en el
  // árbol), debe volver a quedar activo: nunca puede quedarse «ya pulsado».
  @override
  void didUpdateWidget(ContinueButton old) {
    super.didUpdateWidget(old);
    _pressed = false;
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: context.s(110),
    child: DelayedReveal(
      delay: Duration(milliseconds: widget.delayMs),
      child: BounceButton(
        label: widget.label,
        color: widget.color,
        fontSize: 30,
        minWidth: 300,
        onTap: () {
          if (_pressed) return;
          _pressed = true;
          widget.onTap();
        },
      ),
    ),
  );
}
