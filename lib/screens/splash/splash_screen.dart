import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../widgets/brand_scaffold.dart';
import '../../widgets/fade_slide_in.dart';

/// Açılış ekranı (S-00). Şartname: `docs/prompts/splash-screen.md`.
/// Beyaz zemin; ad, logo ve yatay dolum çubuğu. Dolum bitince [onFinished].
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(seconds: 2),
  });

  final VoidCallback onFinished;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _done = false;

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    // Sistem temasından bağımsız: her zaman açık tema, beyaz zemin.
    final theme = AppTheme.light();
    final scheme = theme.colorScheme;
    final reduce = MediaQuery.of(context).disableAnimations;
    final duration = reduce
        ? const Duration(milliseconds: 600)
        : widget.duration;
    return BrandScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.contentMaxWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeSlideIn(
                    offset: -16,
                    // Dar ekranda ya da büyük metin ölçeğinde tek satıra sığar.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Bulan Var',
                        style: theme.textTheme.displayMedium?.copyWith(
                          // Ham temada punto yok; verilmezse 14 px çizilir.
                          fontSize: 45,
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.fieldGap),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 150),
                    offset: 0,
                    scaleFrom: 0.85,
                    child: Semantics(
                      label: 'Bulan Var logosu',
                      child: Image.asset('assets/logo/logo.png', height: 140),
                    ),
                  ),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: 220,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: duration,
                      curve: Curves.easeInOut,
                      onEnd: _finish,
                      builder: (context, v, _) => Semantics(
                        label: 'Yükleniyor',
                        value: '%${(v * 100).round()}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: v,
                            minHeight: 8,
                            backgroundColor: scheme.primaryContainer,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
