import 'package:flutter/material.dart';

/// Escala relativa al tamaño real de la pantalla (referencia: 800 px de alto).
extension Responsive on BuildContext {
  double get scale =>
      (MediaQuery.sizeOf(this).shortestSide / 800).clamp(0.62, 1.7).toDouble();

  double s(double v) => v * scale;
}

double scaleForSize(Size size) =>
    (size.shortestSide / 800).clamp(0.62, 1.7).toDouble();
