import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../core/role_access.dart';
import 'notifications_source.dart';

/// Yüzen, cam efektli alt gezinme çubuğu. Şartname:
/// `docs/prompts/motion-navigation.md` §6.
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final createSelected = tabs[selectedIndex].id == AppTab.create;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(alpha: 0.12),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: NavigationBarTheme(
                data: NavigationBarThemeData(
                  height: 72,
                  elevation: 0,
                  backgroundColor: scheme.surfaceContainerHigh.withValues(
                    alpha: 0.82,
                  ),
                  surfaceTintColor: Colors.transparent,
                  indicatorColor: createSelected
                      ? Colors.transparent
                      : scheme.primaryContainer,
                  indicatorShape: const StadiumBorder(),
                  iconTheme: WidgetStateProperty.resolveWith(
                    (states) => IconThemeData(
                      color: states.contains(WidgetState.selected)
                          ? scheme.onPrimaryContainer
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                  labelTextStyle: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);
                    return TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    );
                  }),
                ),
                child: NavigationBar(
                  selectedIndex: selectedIndex,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  onDestinationSelected: (i) {
                    if (i != selectedIndex) HapticFeedback.selectionClick();
                    onSelected(i);
                  },
                  destinations: [
                    for (final t in tabs)
                      NavigationDestination(
                        icon: t.id == AppTab.create
                            ? const _CreateIcon(bounce: false)
                            : _badged(t.id, _NavIcon(t.icon, bounce: false)),
                        selectedIcon: t.id == AppTab.create
                            ? const _CreateIcon(bounce: true)
                            : _badged(
                                t.id,
                                _NavIcon(t.selectedIcon, bounce: true),
                              ),
                        label: t.label,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _badged(AppTab tab, Widget icon) =>
    tab == AppTab.notifications ? NotificationsBadge(child: icon) : icon;

/// Seçilince 0.75 → 1 ölçeğinde sıçrayarak beliren ikon.
class _Bounce extends StatelessWidget {
  const _Bounce({required this.enabled, required this.child});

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

class _NavIcon extends StatelessWidget {
  const _NavIcon(this.icon, {required this.bounce});

  final IconData icon;
  final bool bounce;

  @override
  Widget build(BuildContext context) =>
      _Bounce(enabled: bounce, child: Icon(icon));
}

/// "İlan Ver" sekmesi: diğerlerinden ayrışan turuncu hap.
class _CreateIcon extends StatelessWidget {
  const _CreateIcon({required this.bounce});

  final bool bounce;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return _Bounce(
      enabled: bounce,
      child: Container(
        width: 44,
        height: 32,
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [s.tertiary, Color.lerp(s.tertiary, s.onTertiary, 0.2)!],
          ),
          shadows: [
            BoxShadow(
              color: s.tertiary.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(Icons.add, color: s.onTertiary, size: 24),
      ),
    );
  }
}
