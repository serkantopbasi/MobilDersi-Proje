import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Sekme her seçildiğinde artan sayaç; altındaki [FadeSlideIn]'ler değişince
/// animasyonu baştan oynatır (`IndexedStack` sekmeleri ekran dışında kurar).
/// Şartname: `docs/prompts/motion-navigation.md` §4.1.
class TabReplay extends InheritedWidget {
  const TabReplay({super.key, required this.generation, required super.child});

  final int generation;

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabReplay>()?.generation ?? 0;

  @override
  bool updateShouldNotify(TabReplay old) => old.generation != generation;
}

/// Çocuğu bir kez solarak (ve isteğe bağlı kayarak/büyüyerek) gösterir.
/// Şartname: `docs/prompts/motion-navigation.md` §4. Zamanlayıcı kullanmaz;
/// hareket azaltma açıksa animasyonsuzdur.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = -16,
    this.scaleFrom = 1,
    this.enabled = true,
  });

  final Widget child;
  final Duration delay;
  final double offset;
  final double scaleFrom;
  final bool enabled;

  /// Listede i. öğe için: ilk [AppMotion.maxStaggered] öğe sırayla gelir.
  factory FadeSlideIn.staggered(int index, {Key? key, required Widget child}) =>
      FadeSlideIn(
        key: key,
        delay: AppMotion.delayFor(index),
        enabled: index < AppMotion.maxStaggered,
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    if (!enabled || MediaQuery.of(context).disableAnimations) return child;
    final total = delay + AppMotion.normal;
    final begin = delay.inMilliseconds / total.inMilliseconds;
    final interval = Interval(begin, 1, curve: AppMotion.enter);
    return TweenAnimationBuilder<double>(
      key: ValueKey(TabReplay.of(context)),
      tween: Tween(begin: 0, end: 1),
      duration: total,
      child: child,
      builder: (context, t, child) {
        final p = interval.transform(t);
        Widget w = Transform.translate(
          offset: Offset(0, (1 - p) * offset),
          child: child,
        );
        if (scaleFrom != 1) {
          w = Transform.scale(scale: scaleFrom + (1 - scaleFrom) * p, child: w);
        }
        return Opacity(opacity: p, alwaysIncludeSemantics: true, child: w);
      },
    );
  }
}
