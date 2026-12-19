import 'package:flutter/material.dart';

import '../core/category_icons.dart';
import '../models/item.dart';
import 'status_chip.dart';

String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

/// Liste kartı: kategori ikonu, başlık, ilçe · tarih, açıklama özeti.
class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.item,
    required this.onTap,
    this.categoryIconKey,
    this.showStatus = false,
    this.now,
  });

  final Item item;
  final VoidCallback onTap;

  /// Kategorinin ikon anahtarı (referans veriden); yoksa varsayılan ikon.
  final String? categoryIconKey;

  /// İlanlarım'da durum rozeti gösterilir.
  final bool showStatus;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expired =
        item.status == ItemStatus.active && item.isExpired(now ?? DateTime.now());
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(categoryIcon(categoryIconKey ?? 'other'),
                color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text('${item.districtName} · ${formatDate(item.eventDate)}',
                    style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium),
                if (showStatus) ...[
                  const SizedBox(height: 8),
                  StatusChip(item.status, expired: expired),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
