import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/items_provider.dart';
import '../../providers/reference_provider.dart';
import '../../models/item.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/item_card.dart';
import '../../widgets/paged_list_view.dart';
import '../../widgets/stat_tiles.dart';
import 'item_form_screen.dart';
import 'item_detail_screen.dart';

/// İlanlarım (S-11): tüm durumlar, durum rozetiyle.
class MyItemsScreen extends StatelessWidget {
  const MyItemsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final ref = context.watch<ReferenceProvider>();
    Widget body;
    if (items.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (items.error != null && items.myItems.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ErrorBanner(message: items.error!),
            const SizedBox(height: AppSpacing.fieldGap),
            OutlinedButton(
              onPressed: items.restart,
              child: const Text('Yeniden dene'),
            ),
          ],
        ),
      );
    } else if (items.myItems.isEmpty) {
      body = EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Henüz ilan vermediniz.',
        message: 'İlan Ver sekmesinden ilk ilanınızı oluşturabilirsiniz.',
        actionLabel: 'İlan ver',
        onAction: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const ItemFormScreen(initialType: ItemType.lost),
          ),
        ),
      );
    } else {
      final now = DateTime.now();
      final active = items.myItems
          .where((i) => i.status == ItemStatus.active && !i.isExpired(now))
          .length;
      final pending = items.myPendingCount;
      final other = items.myItems.length - active - pending;
      final limit = items.maxPending;
      final full = pending >= limit;
      final scheme = Theme.of(context).colorScheme;
      body = PagedListView(
        padding: const EdgeInsets.all(AppSpacing.fieldGap),
        header: [
          FadeSlideIn.staggered(
            0,
            child: StatsRow(
              cards: [
                StatCard(
                  Icons.campaign_outlined,
                  'Yayındaki',
                  active,
                  false,
                  ActionTone.primary,
                ),
                StatCard(
                  Icons.hourglass_empty,
                  'Onayda',
                  pending,
                  false,
                  ActionTone.accent,
                ),
                StatCard(
                  Icons.inventory_2_outlined,
                  'Diğer',
                  other,
                  false,
                  ActionTone.neutral,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.toBanner),
          FadeSlideIn.staggered(
            1,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 2,
                      children: [
                        Text(
                          'Onay bekleyen: $pending/$limit',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (full)
                          Text(
                            'Sınıra ulaştın',
                            style: TextStyle(
                              color: scheme.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (pending / limit).clamp(0, 1),
                        minHeight: 8,
                        color: full ? scheme.error : scheme.tertiary,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.fieldGap),
        ],
        itemCount: items.myItems.length,
        itemBuilder: (context, n) {
          final i = items.myItems[n];
          return FadeSlideIn.staggered(
            n + 2,
            key: ValueKey(i.id),
            child: ItemCard(
              item: i,
              showStatus: true,
              categoryIconKey: ref.categoryIconKey(i.categoryId),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ItemDetailScreen(itemId: i.id),
                ),
              ),
            ),
          );
        },
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('İlanlarım')),
      body: body,
    );
  }
}
