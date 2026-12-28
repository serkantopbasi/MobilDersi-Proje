import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/brand_scaffold.dart';

/// Tasarım belirteçleri. Ölçüler `docs/prompts/login-screen.md` §4.1 ve
/// `docs/prompts/visual-design.md` §3.2'den gelir.
/// Hareket belirteçleri (docs/prompts/motion-navigation.md §3).
class AppMotion {
  const AppMotion._();

  static const Duration fast = Duration(milliseconds: 180);
  static const Duration normal = Duration(milliseconds: 360);
  static const Duration slow = Duration(milliseconds: 600);
  static const Duration stagger = Duration(milliseconds: 55);

  /// Art arda animasyonlanacak en çok öğe sayısı; sonrakiler animasyonsuz.
  static const int maxStaggered = 8;

  static const Curve enter = Curves.easeOutCubic;
  static const Curve bounce = Curves.easeOutBack;

  /// i. öğenin giriş gecikmesi.
  static Duration delayFor(int i) => stagger * i;
}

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
  static const double radiusInput = 14;
  static const double radiusCard = 18;
  static const double radiusHero = 28;
  static const double radiusChip = 10;
  static const double buttonHeight = 52;
  static const double sectionGap = 24;
  static const double listGap = 10;
}

/// Marka renkleri: logo teal (birincil) + turuncu (vurgu). Yalnız bu dosyada
/// sabit renk bulunur; ekranlar renkleri temadan alır.
class AppTheme {
  const AppTheme._();

  static const _seed = Color(0xFF0E8C93);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(seedColor: _seed, brightness: brightness).copyWith(
          tertiary: dark ? const Color(0xFFFFB77C) : const Color(0xFFE8710A),
          onTertiary: dark ? const Color(0xFF4A2400) : Colors.white,
          tertiaryContainer: dark
              ? const Color(0xFF5C2E00)
              : const Color(0xFFFFDDC2),
          onTertiaryContainer: dark
              ? const Color(0xFFFFDCC2)
              : const Color(0xFF3A1B00),
        );

    final cardColor = dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;

    RoundedRectangleBorder rounded(double r) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
    OutlineInputBorder inputBorder(Color c, [double w = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
          borderSide: BorderSide(color: c, width: w),
        );

    final base = ThemeData(brightness: brightness, useMaterial3: true);
    final text = base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );

    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      textTheme: text,
      // Zemin ve süs her rotada BrandPageTransitionsBuilder'dan gelir.
      scaffoldBackgroundColor: Colors.transparent,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: BrandPageTransitionsBuilder(
            ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.iOS: BrandPageTransitionsBuilder(
            CupertinoPageTransitionsBuilder(),
          ),
          TargetPlatform.macOS: BrandPageTransitionsBuilder(
            CupertinoPageTransitionsBuilder(),
          ),
          TargetPlatform.linux: BrandPageTransitionsBuilder(
            ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.windows: BrandPageTransitionsBuilder(
            ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.fuchsia: BrandPageTransitionsBuilder(
            ZoomPageTransitionsBuilder(),
          ),
        },
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        // Şeffaf üst çubukta Flutter zemini koyu sayıp saati beyaz çiziyordu.
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        toolbarHeight: 68,
        titleTextStyle: text.headlineSmall?.copyWith(
          color: scheme.onSurface,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 2,
        shadowColor: scheme.primary.withValues(alpha: 0.22),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        border: inputBorder(scheme.outlineVariant),
        enabledBorder: inputBorder(scheme.outlineVariant),
        focusedBorder: inputBorder(scheme.primary, 2),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(scheme.error, 2),
        disabledBorder: inputBorder(
          scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          shape: rounded(AppSpacing.radiusInput),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: rounded(AppSpacing.radiusInput),
          side: BorderSide(color: scheme.outline),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: rounded(AppSpacing.radiusInput),
          textStyle: text.labelLarge,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: ShapeDecoration(
          shape: const StadiumBorder(),
          color: scheme.primaryContainer,
        ),
        labelColor: scheme.onPrimaryContainer,
        unselectedLabelColor: scheme.onSurfaceVariant,
        labelStyle: text.labelLarge,
        unselectedLabelStyle: text.labelLarge,
        splashBorderRadius: BorderRadius.circular(28),
      ),
      chipTheme: ChipThemeData(
        shape: rounded(AppSpacing.radiusChip),
        side: BorderSide.none,
        backgroundColor: scheme.secondaryContainer,
        labelStyle: text.labelMedium?.copyWith(
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: rounded(AppSpacing.radiusInput),
      ),
      dialogTheme: DialogThemeData(
        shape: rounded(24),
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        space: 1,
        thickness: 1,
      ),
    );
  }
}
