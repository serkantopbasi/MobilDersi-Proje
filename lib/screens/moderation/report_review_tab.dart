import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/claim_validators.dart';
import '../../models/chat_report.dart';
import '../../providers/chat_reports_provider.dart';
import '../../providers/reports_provider.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/review_card.dart';
import '../items/item_detail_screen.dart';
import 'chat_review_screen.dart';

/// Moderasyon · Şikayetler: ilana göre gruplu açık şikayetler.
class ReportReviewTab extends StatelessWidget {
  const ReportReviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsProvider?>();
    final chats = context.watch<ChatReportsProvider?>();
    final groups = reports?.grouped ?? const [];
    final chatGroups = chats?.grouped ?? const <List<ChatReport>>[];
    return StateListBody(
      loading: reports?.loading ?? false,
      error: reports?.error ?? chats?.error,
      onRetry: () {
        reports?.restart();
        chats?.restart();
      },
      isEmpty: groups.isEmpty && chatGroups.isEmpty,
      emptyIcon: Icons.verified_user_outlined,
      emptyTitle: 'Bekleyen şikayet yok.',
      children: [
        for (final g in chatGroups)
          ReviewCard(
            key: ValueKey('chat-${g.first.claimId}'),
            icon: Icons.forum_outlined,
            tone: ActionTone.accent,
            title: g.first.itemTitle,
            subtitle: 'Sohbet şikayeti · ${g.length}',
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChatReviewScreen(claimId: g.first.claimId),
                  ),
                ),
                child: const Text('Sohbeti incele'),
              ),
              FilledButton(
                onPressed: chats!.busy
                    ? null
                    : () => _closeChat(context, chats, g),
                child: const Text('Sonuçlandır'),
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
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ItemDetailScreen(itemId: g.first.itemId),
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

  Future<void> _closeChat(
    BuildContext context,
    ChatReportsProvider chats,
    List<ChatReport> group,
  ) async {
    final note = await showNoteDialog(
      context,
      title: 'Şikayet sonucu',
      label: 'Karar notu (işlem günlüğüne yazılır)',
      validator: validateDecisionNote,
      action: 'Sonuçlandır',
    );
    if (note != null) await chats.close(group, note);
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
