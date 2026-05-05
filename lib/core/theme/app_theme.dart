import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static const Color _primary = Color(0xFF401596);
  static const Color _secondary = Color(0xFF625B71);
  static const Color _tertiary = Color(0xFF7D5260);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = SeedColorScheme.fromSeeds(
      brightness: brightness,
      primaryKey: _primary,
      secondaryKey: _secondary,
      tertiaryKey: _tertiary,
      tones: FlexTones.vivid(brightness),
    );
    return ThemeData(colorScheme: scheme);
  }
}