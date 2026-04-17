import 'package:flutter/material.dart';

class AppTypography {
  static TextTheme textTheme(ColorScheme scheme) {
    final base = Typography.material2021().black;
    return base.copyWith(
      titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

