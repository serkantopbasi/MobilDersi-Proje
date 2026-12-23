import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/items_provider.dart';
import '../../providers/reports_provider.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/review_card.dart';
import '../items/item_detail_screen.dart';

/// Moderasyon · Şikayetler: ilana göre gruplu açık şikayetler.
class ReportReviewTab extends StatelessWidget {
  const ReportReviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsProvider?>();
    final items = context.watch<ItemsProvider>();
    final groups = reports?.grouped ?? const [];
    return StateListBody(
      loading: reports?.loading ?? false,
      error: reports?.error,
      onRetry: () => reports?.restart(),
      isEmpty: groups.isEmpty,
      emptyIcon: Icons.verified_user_outlined,
      emptyTitle: 'Bekleyen şikayet yok.',
      children: [
        for (final (n, g) in groups.indexed)
          FadeSlideIn.staggered(
            n,
            key: ValueKey(g.first.itemId),
            child: ReviewCard(
              icon: Icons.flag_outlined,
              tone: ActionTone.accent,
              title: g.first.itemTitle,
              subtitle: '${g.length} şikayet',
              actions: [
                if (items.byId(g.first.itemId) != null)
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ItemDetailScreen(itemId: g.first.itemId),
                      ),
                    ),
                    child: const Text('İlanı gör'),
                  ),
                OutlinedButton(
                  onPressed: reports!.busy
                      ? null
                      : () => reports.resolve(g, remove: false),
                  child: const Text('Şikayeti reddet'),
                ),
                FilledButton(
                  onPressed: reports.busy
                      ? null
                      : () => _confirmRemove(
                          context,
                          () => reports.resolve(g, remove: true),
                        ),
                  child: const Text('İlanı kaldır'),
                ),
              ],
              children: [
                for (final r in g)
                  NoteBox(
                    r.details == null
                        ? '• ${r.reason.label}'
                        : '• ${r.reason.label}: ${r.details}',
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    Future<bool> Function() remove,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('İlan kaldırılsın mı?'),
        content: const Text('İlan yayından kalkar; bu işlem geri alınamaz.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Kaldır'),
          ),
        ],
      ),
    );
    if (ok == true) await remove();
  }
}
