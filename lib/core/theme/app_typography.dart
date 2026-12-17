import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Tipografías locales: Fredoka (títulos) y Nunito (textos).
class AppText {
  AppText._();

  static const _shadow = [
    Shadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 2)),
  ];

  static TextStyle title(
    double size, {
    Color color = AppColors.warmWhite,
    double weight = 700,
    bool shadow = true,
  }) => TextStyle(
    fontFamily: 'Fredoka',
    fontSize: size,
    height: 1.12,
    color: color,
    fontVariations: [FontVariation('wght', weight)],
    shadows: shadow ? _shadow : null,
  );

  static TextStyle body(
    double size, {
    Color color = AppColors.warmWhite,
    double weight = 700,
    bool shadow = false,
  }) => TextStyle(
    fontFamily: 'Nunito',
    fontSize: size,
    height: 1.25,
    color: color,
    fontVariations: [FontVariation('wght', weight)],
    shadows: shadow ? _shadow : null,
  );
}
