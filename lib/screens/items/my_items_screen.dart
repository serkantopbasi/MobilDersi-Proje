import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/item_validators.dart';
import '../../providers/items_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/item_card.dart';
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
      body = const EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Henüz ilan vermediniz.',
        message: 'İlan Ver sekmesinden ilk ilanınızı oluşturabilirsiniz.',
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.all(AppSpacing.fieldGap),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Onay bekleyen: ${items.myPendingCount}/$maxPendingItems',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          for (final (n, i) in items.myItems.indexed)
            FadeSlideIn.staggered(
              n,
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
            ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('İlanlarım')),
      body: body,
    );
  }
}
