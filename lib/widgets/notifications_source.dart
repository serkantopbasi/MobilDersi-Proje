import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_notification.dart';
import '../providers/claims_provider.dart';
import '../providers/items_provider.dart';
import '../providers/messages_provider.dart';
import '../providers/notifications_provider.dart';
import '../providers/saved_search_provider.dart';

/// Açık sağlayıcılardan güncel bildirim listesini toplar ve değişimleri izler.
List<AppNotification> watchNotifications(BuildContext context) {
  final uid = context.watch<NotificationsProvider>().uid;
  if (uid == null) return const [];
  final items = context.watch<ItemsProvider>();
  final claims = context.watch<ClaimsProvider>();
  final messages = context.watch<MessagesProvider>();
  return buildNotifications(
    uid: uid,
    myItems: items.myItems,
    myClaims: claims.myClaims,
    incomingClaims: claims.incomingClaims,
    matches: claims.visibleMyMatches,
    handovers: claims.myHandovers,
    conversations: messages.conversations,
    searches: context.watch<SavedSearchProvider?>()?.entries ?? const [],
    activeItems: items.activeItems,
  );
}

/// Alt çubuk ikonuna okunmamış sayısı. Sağlayıcı yoksa (testler) yalnız ikon.
class NotificationsBadge extends StatelessWidget {
  const NotificationsBadge({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationsProvider?>();
    if (provider == null || !provider.loaded) return child;
    final count = provider.unreadCount(watchNotifications(context));
    if (count == 0) return child;
    return Badge.count(count: count, child: child);
  }
}
