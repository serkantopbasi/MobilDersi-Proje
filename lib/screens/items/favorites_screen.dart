import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/item.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/items_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/item_card.dart';
import '../../widgets/item_resolver.dart';
import 'item_detail_screen.dart';

/// Favorilerim (US-16) — docs/modules/items.md "Favoriler".
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Favorilerim')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: StateListBody(
            loading: favorites.loading,
            error: favorites.error,
            onRetry: favorites.retry,
            isEmpty: favorites.ids.isEmpty,
            emptyIcon: Icons.favorite_border,
            emptyTitle: 'Henüz favori ilanın yok.',
            children: [
              for (final id in favorites.ids)
                _Favorite(key: ValueKey(id), itemId: id),
            ],
          ),
        ),
      ),
    );
  }
}

class _Favorite extends StatelessWidget {
  const _Favorite({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context) {
    final cached = context.watch<ItemsProvider>().byId(itemId);
    return cached != null
        ? _card(context, cached)
        : ItemResolver(
            itemId: itemId,
            builder: (context, item, waiting) {
              if (item != null) return _card(context, item);
              if (waiting) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.visibility_off_outlined),
                  title: const Text('İlan artık görüntülenemiyor'),
                  trailing: IconButton(
                    tooltip: 'Favorilerden çıkar',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _remove(context),
                  ),
                ),
              );
            },
          );
  }

  Widget _card(BuildContext context, Item item) => ItemCard(
    item: item,
    showStatus: true,
    categoryIconKey: context.watch<ReferenceProvider>().categoryIconKey(
      item.categoryId,
    ),
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ItemDetailScreen(itemId: itemId)),
    ),
  );

  Future<void> _remove(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<FavoritesProvider>().toggle(itemId);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }
}
