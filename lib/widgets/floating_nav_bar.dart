import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../core/role_access.dart';
import 'notifications_source.dart';

/// Yüzen alt gezinme çubuğu: seçili sekmeye kayan dolgu ve çubuktan taşan
/// yuvarlak "İlan Ver" düğmesi. Şartname: `docs/prompts/motion-navigation.md` §6.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.tabs,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<AppDestination> tabs;

  static const barHeight = 70.0;

  /// "İlan Ver" düğmesinin çubuğun üstüne taştığı pay.
  static const lift = 20.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final createSelected = tabs[selectedIndex].id == AppTab.create;
    final raised = tabs.any((t) => t.id == AppTab.create) ? lift : 0.0;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
        // Çok büyük yazı ölçeği sabit yükseklikli çubuğu taşırmasın.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: SizedBox(
            height: barHeight + raised,
            child: LayoutBuilder(
              builder: (context, box) {
                final cell = box.maxWidth / tabs.length;
                return Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: barHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(barHeight / 2),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(alpha: 0.6),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: scheme.primary.withValues(alpha: 0.16),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                            BoxShadow(
                              color: scheme.shadow.withValues(alpha: 0.06),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedPositioned(
                      duration: reduceMotion ? Duration.zero : AppMotion.normal,
                      curve: AppMotion.enter,
                      left: cell * selectedIndex + 3,
                      width: cell - 6,
                      bottom: 7,
                      height: barHeight - 14,
                      child: AnimatedOpacity(
                        duration: reduceMotion ? Duration.zero : AppMotion.fast,
                        opacity: createSelected ? 0 : 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                scheme.primary,
                                Color.alphaBlend(
                                  Colors.black.withValues(alpha: 0.22),
                                  scheme.primary,
                                ),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: scheme.primary.withValues(alpha: 0.32),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Material(
                        type: MaterialType.transparency,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (i, t) in tabs.indexed)
                              Expanded(
                                child: FloatingNavItem(
                                  destination: t,
                                  selected: i == selectedIndex,
                                  onTap: () {
                                    if (i != selectedIndex) {
                                      HapticFeedback.selectionClick();
                                    }
                                    onSelected(i);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Çubuktaki tek sekme: ikon + her zaman görünen etiket.
class FloatingNavItem extends StatelessWidget {
  const FloatingNavItem({
    super.key,
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final AppDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final create = destination.id == AppTab.create;
    final color = create
        ? (selected ? scheme.tertiary : scheme.onSurfaceVariant)
        : (selected ? scheme.onPrimary : scheme.onSurfaceVariant);
    final icon = Icon(
      selected ? destination.selectedIcon : destination.icon,
      color: color,
      size: 24,
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: InkResponse(
        onTap: onTap,
        radius: 38,
        highlightShape: BoxShape.circle,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (create)
              _Bounce(
                key: ValueKey(selected),
                enabled: selected,
                child: const _CreateButton(),
              )
            else
              _Bounce(
                key: ValueKey(selected),
                enabled: selected,
                child: _badged(destination.id, icon),
              ),
            SizedBox(height: create ? 2 : 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  destination.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 13),
          ],
        ),
      ),
    );
  }
}

Widget _badged(AppTab tab, Widget icon) =>
    tab == AppTab.notifications ? NotificationsBadge(child: icon) : icon;

/// Seçilince 0.75 → 1 ölçeğinde sıçrayarak beliren ikon.
/// Seçilince 0.75 → 1 ölçeğinde sıçrayarak beliren ikon.
class _Bounce extends StatelessWidget {
  const _Bounce({super.key, required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled || MediaQuery.of(context).disableAnimations) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.75, end: 1),
      duration: AppMotion.normal,
      curve: AppMotion.bounce,
      child: child,
      builder: (_, v, c) => Transform.scale(scale: v, child: c),
    );
  }
}

/// "İlan Ver": beyaz halkalı, turuncu yuvarlak düğme.
class _CreateButton extends StatelessWidget {
  const _CreateButton();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: s.surfaceContainerLowest, width: 4),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(s.tertiary, Colors.white, 0.18)!,
            Color.lerp(s.tertiary, Colors.black, 0.08)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: s.tertiary.withValues(alpha: 0.42),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(Icons.add_rounded, color: s.onTertiary, size: 30),
    );
  }
}
