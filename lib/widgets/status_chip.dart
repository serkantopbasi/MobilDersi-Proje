import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/item.dart';

/// İlan durum rozeti: ikon + metin (renk tek başına bilgi taşımaz).
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.expired = false});

  final ItemStatus status;

  /// Yayında görünen ama süresi dolmuş ilan için "Süresi doldu" gösterir.
  final bool expired;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final (icon, bg, fg) = switch (status) {
      _ when expired => (
        Icons.timer_off_outlined,
        s.surfaceContainerHighest,
        s.onSurfaceVariant,
      ),
      ItemStatus.pending => (
        Icons.hourglass_empty,
        s.tertiaryContainer,
        s.onTertiaryContainer,
      ),
      ItemStatus.active => (
        Icons.check_circle_outline,
        s.primaryContainer,
        s.onPrimaryContainer,
      ),
      ItemStatus.matched => (
        Icons.link,
        s.secondaryContainer,
        s.onSecondaryContainer,
      ),
      ItemStatus.returned => (
        Icons.verified_outlined,
        s.primaryContainer,
        s.onPrimaryContainer,
      ),
      ItemStatus.closed || ItemStatus.expired => (
        Icons.lock_outline,
        s.surfaceContainerHighest,
        s.onSurfaceVariant,
      ),
      ItemStatus.rejected ||
      ItemStatus.removed => (Icons.block, s.errorContainer, s.onErrorContainer),
      ItemStatus.underReview => (
        Icons.search,
        s.tertiaryContainer,
        s.onTertiaryContainer,
      ),
    };
    final label = expired ? 'Süresi doldu' : status.label;
    return Semantics(
      label: 'Durum: $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
