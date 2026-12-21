import 'package:flutter/material.dart';

import 'action_tile.dart';

/// Ortak istatistik kartı ve sayaç (ana sayfa + İlanlarım).
/// Şartname: `docs/prompts/user-role.md` §5c.

/// Eşit yükseklikte yan yana istatistik kartları.
class StatsRow extends StatelessWidget {
  const StatsRow({super.key, required this.cards});

  final List<StatCard> cards;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, c) in cards.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: c),
        ],
      ],
    ),
  );
}

class StatCard extends StatelessWidget {
  const StatCard(
    this.icon,
    this.label,
    this.value,
    this.loading,
    this.tone, {
    super.key,
  });

  final IconData icon;
  final String label;
  final int value;
  final bool loading;
  final ActionTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w800,
      color: theme.colorScheme.onSurface,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(icon, tone: tone, size: 34),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: loading
                  ? Text('–', style: style)
                  : CountUp(value: value, style: style),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) {
      return Text('$value', style: style);
    }
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: value),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text('$v', style: style),
    );
  }
}
