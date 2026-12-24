import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';

/// Köşeye yaslı, kenarı beyaza eriyen tek renkli yumuşak çeyrek daire.
class BrandCorner extends StatelessWidget {
  const BrandCorner({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final scheme = Theme.of(context).colorScheme;
    final size = math.min(width * 0.6, 260.0);
    return Positioned(
      left: 0,
      top: 0,
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              // Tek renk (teal), yalnız saydamlık değişir: kenarı sert değil,
              // beyaza eriyen yumuşak bir çeyrek daire.
              gradient: RadialGradient(
                center: Alignment.topLeft,
                radius: 1,
                colors: [
                  scheme.primary.withValues(alpha: 0.26),
                  scheme.primary.withValues(alpha: 0.10),
                  scheme.primary.withValues(alpha: 0),
                ],
                stops: const [0, 0.6, 1],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opak marka zemini: beyaz (koyu temada yüzey rengi) + sol üst çeyrek daire.
/// Şartname: `docs/prompts/visual-design.md` §5.7.
class BrandBackground extends StatelessWidget {
  const BrandBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final dark = s.brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? s.surface : s.surfaceContainerLowest,
      child: Stack(
        children: [
          const BrandCorner(),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

/// Her sayfa rotasını [BrandBackground] ile sarar; geçiş animasyonu korunur.
class BrandPageTransitionsBuilder extends PageTransitionsBuilder {
  const BrandPageTransitionsBuilder(this.inner);

  final PageTransitionsBuilder inner;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => inner.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    BrandBackground(child: child),
  );
}

/// Açılış ve giriş ekranlarının zemini: sistem temasından bağımsız (açık tema).
class BrandScaffold extends StatelessWidget {
  const BrandScaffold({super.key, required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.light();
    return Theme(
      data: theme,
      // Üst çubuğu olmayan ekranlarda da durum çubuğu koyu yazılır.
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: theme.colorScheme.surfaceContainerLowest,
          body: Stack(
            children: [
              const BrandCorner(),
              Positioned.fill(child: body),
            ],
          ),
        ),
      ),
    );
  }
}
