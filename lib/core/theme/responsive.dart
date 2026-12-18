import 'package:flutter/material.dart';

/// Escala relativa al tamaño real de la pantalla.
///
/// En horizontal la referencia es el alto (800 px). En vertical (móvil) se usa
/// el ancho, para que los textos no queden diminutos en pantallas estrechas.
double scaleForSize(Size size) {
  if (size.height > size.width * 1.05) {
    return (size.width / 520).clamp(0.62, 1.3).toDouble();
  }
  return (size.shortestSide / 800).clamp(0.56, 1.7).toDouble();
}

extension Responsive on BuildContext {
  double get scale => scaleForSize(MediaQuery.sizeOf(this));

  double s(double v) => v * scale;

  /// Pantalla más alta que ancha (móvil en vertical).
  bool get isPortrait {
    final s = MediaQuery.sizeOf(this);
    return s.height > s.width * 1.05;
  }

  /// Pantalla baja (móvil en horizontal): hay que ahorrar espacio vertical.
  bool get isShort => MediaQuery.sizeOf(this).height < 520;
}

/// Dos zonas lado a lado en horizontal y apiladas en vertical.
///
/// [first]/[second] se muestran en ese orden (izquierda→derecha o arriba→abajo).
class AdaptiveSplit extends StatelessWidget {
  const AdaptiveSplit({
    super.key,
    required this.first,
    required this.second,
    this.flex = const [1, 1],
    this.portraitFlex,
    this.gap = 24,
  });

  final Widget first;
  final Widget second;

  /// Proporción en horizontal.
  final List<int> flex;

  /// Proporción en vertical (por defecto la misma que en horizontal).
  final List<int>? portraitFlex;
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (context.isPortrait) {
      final f = portraitFlex ?? flex;
      return Column(
        children: [
          Expanded(flex: f[0], child: first),
          SizedBox(height: gap),
          Expanded(flex: f[1], child: second),
        ],
      );
    }
    return Row(
      children: [
        Expanded(flex: flex[0], child: first),
        SizedBox(width: gap),
        Expanded(flex: flex[1], child: second),
      ],
    );
  }
}
