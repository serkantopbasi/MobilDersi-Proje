import 'package:flutter/material.dart';

/// Tasarım belirteçleri. Ölçüler `docs/prompts/login-screen.md` §4.1'den gelir.
class AppSpacing {
  const AppSpacing._();

  static const double screenPadding = 24;
  static const double contentMaxWidth = 420;
  static const double logoHeight = 120;
  static const double logoToTitle = 12;
  static const double titleToForm = 32;
  static const double fieldGap = 16;
  static const double toBanner = 12;
  static const double toButton = 24;
  static const double buttonGap = 8;
  static const double radius = 12;
  static const double buttonHeight = 52;
}

class AppTheme {
  const AppTheme._();

  static const _seed = Colors.teal;

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radius),
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          shape: shape,
        ),
      ),
    );
  }
}
