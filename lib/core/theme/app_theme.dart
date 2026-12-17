import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.magic,
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: AppColors.night,
    fontFamily: 'Nunito',
    splashFactory: NoSplash.splashFactory,
  );
}
