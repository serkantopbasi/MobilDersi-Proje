import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'brand_scaffold.dart';
import 'fade_slide_in.dart';

/// Giriş, kayıt ve engellendi ekranlarının ortak düzeni
/// (docs/prompts/visual-design.md §5.8): beyaz marka zemini, logo, başlık,
/// form kartı ve altında ikincil eylemler.
class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.card,
    this.footer = const [],
    this.icon,
  });

  final String title;
  final String subtitle;
  final Widget card;
  final List<Widget> footer;

  /// Verilirse logo yerine uyarı simgesi gösterilir.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return BrandScaffold(
      body: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          return SafeArea(
            child: Stack(
              children: [
                Center(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(AppSpacing.screenPadding),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSpacing.contentMaxWidth,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FadeSlideIn.staggered(
                            0,
                            child: Column(
                              children: [
                                _Emblem(icon: icon),
                                const SizedBox(height: AppSpacing.logoToTitle),
                                Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(
                                        color: scheme.primary,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.5,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  subtitle,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sectionGap),
                          FadeSlideIn.staggered(
                            1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusHero,
                                ),
                                border: Border.all(
                                  color: scheme.outlineVariant,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: scheme.primary.withValues(
                                      alpha: 0.12,
                                    ),
                                    blurRadius: 30,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: card,
                              ),
                            ),
                          ),
                          if (footer.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.fieldGap),
                            FadeSlideIn.staggered(
                              2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: footer,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (canPop)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: IconButton(
                      tooltip: 'Geri',
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Emblem extends StatelessWidget {
  const _Emblem({this.icon});

  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final child = icon == null
        ? Semantics(
            label: 'Bulan Var logosu',
            child: Image.asset('assets/logo/logo.png', height: 72),
          )
        : ExcludeSemantics(child: Icon(icon, size: 56, color: scheme.error));
    return Center(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.22),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}
