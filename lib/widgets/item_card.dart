import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/category_icons.dart';
import '../models/item.dart';
import 'action_tile.dart';
import 'status_chip.dart';

String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

/// Liste kartı: kategori ikon kutusu, tür etiketi, başlık, ilçe · tarih, açıklama özeti.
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
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final expired =
        item.status == ItemStatus.active &&
        item.isExpired(now ?? DateTime.now());
    final lost = item.type == ItemType.lost;
    final tone = lost ? ActionTone.accent : ActionTone.primary;
    final base = lost ? scheme.tertiary : scheme.primary;
    // Dolu etiket: tür rengi %22 koyulaştırılır (beyaz metinle kontrast ≥ 4,5:1).
    final tagBg = Color.alphaBlend(Colors.black.withValues(alpha: 0.22), base);
    const tagFg = Colors.white;
    final created = item.createdAt;
    final isNew =
        created != null &&
        (now ?? DateTime.now()).difference(created) <=
            const Duration(hours: 48) &&
        !(now ?? DateTime.now()).isBefore(created);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.listGap),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(child: Container(width: 5, color: base)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconBadge(
                          categoryIcon(categoryIconKey ?? 'other'),
                          tone: tone,
                          size: 48,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tagBg,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusChip,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          lost
                                              ? Icons.search_off
                                              : Icons.inventory_2_outlined,
                                          size: 12,
                                          color: tagFg,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          item.type.label,
                                          style: TextStyle(
                                            color: tagFg,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isNew) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: scheme.secondaryContainer,
                                        borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusChip,
                                        ),
                                      ),
                                      child: Text(
                                        'Yeni',
                                        style: TextStyle(
                                          color: scheme.onSecondaryContainer,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  if (item.photoCount > 0) ...[
                                    const SizedBox(width: 6),
                                    Semantics(
                                      label: '${item.photoCount} fotoğraf',
                                      child: ExcludeSemantics(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.photo_camera_outlined,
                                              size: 16,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                            const SizedBox(width: 2),
                                            Text(
                                              '${item.photoCount}',
                                              style: theme.textTheme.labelSmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.place_outlined,
                                    size: 14,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 2),
                                  Expanded(
                                    child: Text(
                                      '${item.districtName} · ${formatDate(item.eventDate)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: muted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium,
                              ),
                              if (showStatus) ...[
                                const SizedBox(height: 8),
                                StatusChip(item.status, expired: expired),
                                if ((item.status == ItemStatus.rejected ||
                                        item.status == ItemStatus.removed) &&
                                    (item.rejectionReason ?? '')
                                        .trim()
                                        .isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        size: 14,
                                        color: scheme.error,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          '${item.status == ItemStatus.rejected ? 'Ret' : 'Kaldırma'} nedeni: ${item.rejectionReason!.trim()}',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 12, left: 4),
                          child: Icon(
                            Icons.chevron_right,
                            color: scheme.outline,
                          ),
                        ),
                      ],
                    ),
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
