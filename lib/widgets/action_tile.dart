import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Eylem kartlarının renk tonu: birincil (teal), vurgu (turuncu), nötr.
enum ActionTone { primary, accent, neutral }

(Color bg, Color fg) toneColors(ColorScheme s, ActionTone tone) =>
    switch (tone) {
      ActionTone.primary => (s.primaryContainer, s.onPrimaryContainer),
      ActionTone.accent => (s.tertiaryContainer, s.onTertiaryContainer),
      ActionTone.neutral => (s.secondaryContainer, s.onSecondaryContainer),
    };

/// Renkli yuvarlatılmış kare içinde ikon.
class IconBadge extends StatelessWidget {
  const IconBadge(
    this.icon, {
    super.key,
    this.tone = ActionTone.primary,
    this.size = 44,
  });

  final IconData icon;
  final ActionTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = toneColors(Theme.of(context).colorScheme, tone);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(bg, Colors.white, 0.35)!, bg],
          ),
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Icon(icon, color: fg, size: size * 0.5),
      ),
    );
  }
}

/// Yatay eylem satırı: ikon kutusu + başlık (+ alt başlık) + ok.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.tone = ActionTone.primary,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final ActionTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                IconBadge(icon, tone: tone),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: theme.colorScheme.outline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ana sayfa ızgarası için dikey eylem kartı.
class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.tone = ActionTone.primary,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final ActionTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, _) = toneColors(theme.colorScheme, tone);
    return Card(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [bg.withValues(alpha: 0.45), bg.withValues(alpha: 0)],
                stops: const [0, 0.75],
              ),
            ),
            padding: const EdgeInsets.all(AppSpacing.fieldGap),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                IconBadge(icon, tone: tone),
                const SizedBox(height: 14),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartları iki sütunlu, satırları eşit yükseklikte ızgaraya dizer
/// (`GridView` değil: metin ölçeğinde taşmasın diye).
class ActionGrid extends StatelessWidget {
  const ActionGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: gap));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: children[i]),
              const SizedBox(width: gap),
              Expanded(
                child: i + 1 < children.length
                    ? children[i + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}
