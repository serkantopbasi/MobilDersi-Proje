import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_notification.dart';
import '../../providers/claims_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/item_card.dart';
import '../../widgets/notifications_source.dart';
import '../claims/claims_screen.dart';
import '../claims/handover_screen.dart';
import '../claims/match_suggestions_screen.dart';
import '../items/item_detail_screen.dart';
import '../messages/chat_screen.dart';

/// Bildirimler (S-08).
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static Widget _target(AppNotification n) => switch (n.kind) {
    NotificationKind.itemActive ||
    NotificationKind.itemRejected ||
    NotificationKind.itemRemoved ||
    NotificationKind.savedSearch => ItemDetailScreen(itemId: n.refId),
    NotificationKind.claimReceived => const ClaimsScreen(initialTab: 1),
    NotificationKind.claimApproved ||
    NotificationKind.claimRejected => const ClaimsScreen(),
    NotificationKind.match => const MatchSuggestionsScreen(),
    NotificationKind.handoverScheduled ||
    NotificationKind.handoverCompleted ||
    NotificationKind.handoverCancelled => HandoverScreen(handoverId: n.refId),
    NotificationKind.message => ChatScreen(claimId: n.refId),
  };

  static (IconData, ActionTone) _look(NotificationKind kind) => switch (kind) {
    NotificationKind.itemActive => (
      Icons.check_circle_outline,
      ActionTone.primary,
    ),
    NotificationKind.itemRejected ||
    NotificationKind.itemRemoved => (Icons.block, ActionTone.accent),
    NotificationKind.claimReceived => (
      Icons.move_to_inbox_outlined,
      ActionTone.accent,
    ),
    NotificationKind.claimApproved => (
      Icons.verified_outlined,
      ActionTone.primary,
    ),
    NotificationKind.claimRejected => (
      Icons.cancel_outlined,
      ActionTone.neutral,
    ),
    NotificationKind.match => (Icons.link, ActionTone.primary),
    NotificationKind.handoverScheduled => (
      Icons.event_available_outlined,
      ActionTone.primary,
    ),
    NotificationKind.handoverCompleted => (
      Icons.handshake_outlined,
      ActionTone.primary,
    ),
    NotificationKind.handoverCancelled => (
      Icons.event_busy_outlined,
      ActionTone.neutral,
    ),
    NotificationKind.message => (Icons.chat_bubble_outline, ActionTone.accent),
    NotificationKind.savedSearch => (Icons.saved_search, ActionTone.primary),
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NotificationsProvider>();
    final claims = context.watch<ClaimsProvider>();
    final list = watchNotifications(context);
    final theme = Theme.of(context);
    final unread = state.unreadCount(list);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bildirimler'),
        actions: [
          if (unread > 0)
            IconButton(
              tooltip: 'Tümünü okundu işaretle',
              icon: const Icon(Icons.done_all),
              onPressed: () => state.markRead(list.map((n) => n.id), list),
            ),
        ],
      ),
      body: StateListBody(
        // Akış açılmamışsa (oturum yok) dönen gösterge beklenmez.
        loading:
            claims.loading ||
            (state.uid != null && !state.loaded && state.error == null),
        error: state.error ?? claims.error,
        onRetry: claims.restart,
        isEmpty: list.isEmpty,
        emptyIcon: Icons.notifications_none_outlined,
        emptyTitle: 'Henüz bildirim yok.',
        children: [
          for (final (i, n) in list.indexed)
            FadeSlideIn.staggered(
              i,
              key: ValueKey(n.id),
              child: Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: IconBadge(
                    _look(n.kind).$1,
                    tone: _look(n.kind).$2,
                    size: 40,
                  ),
                  title: Text(
                    n.title,
                    style: TextStyle(
                      fontWeight: state.isUnread(n)
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (n.at != null)
                        Text(
                          formatDate(n.at!),
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                  trailing: state.isUnread(n)
                      ? Semantics(
                          label: 'Okunmadı',
                          child: Icon(
                            Icons.circle,
                            size: 10,
                            color: theme.colorScheme.tertiary,
                          ),
                        )
                      : null,
                  onTap: () {
                    state.markRead([n.id], list);
                    Navigator.of(
                      context,
                    ).push(MaterialPageRoute<void>(builder: (_) => _target(n)));
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
