import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../providers/items_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/item_card.dart';
import '../../widgets/role_guard.dart';
import '../items/item_detail_screen.dart';

/// Moderasyon (S-21): onay bekleyen ilanlar, en eski önce.
class ModerationScreen extends StatelessWidget {
  const ModerationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowed: const {UserRole.moderator, UserRole.admin},
      fallback: Scaffold(
        appBar: AppBar(title: const Text('Moderasyon')),
        body: const EmptyState(
            icon: Icons.lock_outline, title: 'Bu sayfaya erişim izniniz yok.'),
      ),
      child: const _Queue(),
    );
  }
}

class _Queue extends StatelessWidget {
  const _Queue();

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final ref = context.watch<ReferenceProvider>();
    Widget body;
    if (items.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (items.error != null && items.pendingItems.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ErrorBanner(message: items.error!),
          const SizedBox(height: AppSpacing.fieldGap),
          OutlinedButton(
              onPressed: items.restart, child: const Text('Yeniden dene')),
        ]),
      );
    } else if (items.pendingItems.isEmpty) {
      body = const EmptyState(
          icon: Icons.task_alt, title: 'Onay bekleyen ilan yok.');
    } else {
      body = ListView(
        padding: const EdgeInsets.all(AppSpacing.fieldGap),
        children: [
          for (final i in items.pendingItems)
            ItemCard(
              item: i,
              showStatus: true,
              categoryIconKey: ref.categoryIconKey(i.categoryId),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ItemDetailScreen(itemId: i.id))),
            ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text('Moderasyon (${items.pendingItems.length})')),
      body: body,
    );
  }
}
