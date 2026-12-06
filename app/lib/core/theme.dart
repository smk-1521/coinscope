import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color seed = Color(0xFF3D5AFE);
  static const Color gain = Color(0xFF16A34A);
  static const Color loss = Color(0xFFDC2626);

  /// Green for up, red for down, grey for no change / unknown.
  static Color forChange(BuildContext context, double? change) {
    if (change == null || change == 0) {
      return Theme.of(context).colorScheme.onSurfaceVariant;
    }
    return change > 0 ? gain : loss;
  }
}

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.seed,
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: scheme,
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
    ),
  );
}
