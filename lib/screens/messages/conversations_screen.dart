import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/message_models.dart';
import '../../providers/claims_provider.dart';
import '../../providers/messages_provider.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/fade_slide_in.dart';
import 'chat_screen.dart';
import 'chat_style.dart';

/// Mesajlar (S-17): arama, Tümü/Okunmamış ve avatarlı konuşma kartları.
class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  final _query = TextEditingController();
  bool _unreadOnly = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Bulan bensem talep edenin adı, değilsem "İlan sahibi".
  static String _peerName(ClaimsProvider claims, String id) {
    for (final c in claims.incomingClaims) {
      if (c.id == id) return c.claimantName;
    }
    return 'İlan sahibi';
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.watch<MessagesProvider>();
    final claims = context.watch<ClaimsProvider>();
    final uid = messages.uid ?? '';
    final q = _query.text.trim().toLowerCase();
    final visible = [
      for (final c in messages.conversations)
        if ((!_unreadOnly || c.unreadFor(uid) > 0) &&
            (q.isEmpty ||
                '${c.itemTitle} ${_peerName(claims, c.id)} ${c.lastMessage}'
                    .toLowerCase()
                    .contains(q)))
          c,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Mesajlar')),
      body: StateListBody(
        loading: messages.loading,
        error: messages.error,
        onRetry: messages.restart,
        isEmpty: messages.conversations.isEmpty,
        emptyIcon: Icons.forum_outlined,
        emptyTitle: 'Henüz mesaj yok.',
        children: [
          TextField(
            controller: _query,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Konuşma ara',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Aramayı temizle',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(_query.clear),
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Tümü'),
                selected: !_unreadOnly,
                onSelected: (_) => setState(() => _unreadOnly = false),
              ),
              ChoiceChip(
                label: const Text('Okunmamış'),
                selected: _unreadOnly,
                onSelected: (_) => setState(() => _unreadOnly = true),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (visible.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Eşleşen konuşma yok.', textAlign: TextAlign.center),
            ),
          for (final (n, c) in visible.indexed)
            FadeSlideIn.staggered(
              n,
              key: ValueKey(c.id),
              child: ConversationCard(
                conversation: c,
                uid: uid,
                peer: _peerName(claims, c.id),
              ),
            ),
        ],
      ),
    );
  }
}

class ConversationCard extends StatelessWidget {
  const ConversationCard({
    super.key,
    required this.conversation,
    required this.uid,
    required this.peer,
  });

  final Conversation conversation;
  final String uid;
  final String peer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final c = conversation;
    final unread = c.unreadFor(uid);
    final at = c.lastMessageAt;
    final time = at == null
        ? ''
        : DateUtils.isSameDay(at, DateTime.now())
        ? clockOf(at)
        : dayLabel(at);
    final peerRead = c.readAt[c.peerOf(uid)];
    final mine = c.lastSenderId == uid;
    final seen =
        mine && at != null && peerRead != null && !at.isAfter(peerRead);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: s.shadow.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: unread > 0
            ? Color.alphaBlend(s.primary.withValues(alpha: 0.07), s.surface)
            : s.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: unread > 0
                ? s.primary.withValues(alpha: 0.4)
                : s.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => ChatScreen(claimId: c.id)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ChatAvatar(peer, size: 50),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              peer,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              time,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: unread > 0
                                    ? s.primary
                                    : s.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        c.itemTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: s.primary,
                        ),
                      ),
                      Row(
                        children: [
                          if (mine) ...[
                            Icon(
                              seen ? Icons.done_all : Icons.check,
                              size: 15,
                              color: seen ? s.primary : s.onSurfaceVariant,
                              semanticLabel: seen ? 'Okundu' : 'Gönderildi',
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              c.lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: unread > 0
                                    ? s.onSurface
                                    : s.onSurfaceVariant,
                                fontWeight: unread > 0
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (unread > 0) ...[
                            const SizedBox(width: 6),
                            Semantics(
                              label: '$unread okunmamış',
                              excludeSemantics: true,
                              child: Badge.count(
                                count: unread,
                                backgroundColor: s.tertiary,
                                textColor: s.onTertiary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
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
