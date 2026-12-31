import 'claim_models.dart';
import 'item.dart';
import 'message_models.dart';
import 'saved_search.dart';

// Türetilmiş uygulama içi bildirimler
// (docs/modules/messaging-notifications.md §7).

enum NotificationKind {
  itemActive,
  itemRejected,
  itemRemoved,
  claimReceived,
  claimApproved,
  claimRejected,
  match,
  handoverScheduled,
  handoverCompleted,
  handoverCancelled,
  message,
  savedSearch,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.refId,
    this.at,
  });

  /// `tür:kayıt:durum` — durum değişince yeni (okunmamış) bir kimlik olur.
  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final String refId;
  final DateTime? at;
}

/// Kullanıcının okuyabildiği kayıtlardan bildirim listesi; en yeni önce.
List<AppNotification> buildNotifications({
  required String uid,
  List<Item> myItems = const [],
  List<Claim> myClaims = const [],
  List<Claim> incomingClaims = const [],
  List<ItemMatch> matches = const [],
  List<Handover> handovers = const [],
  List<Conversation> conversations = const [],
  List<SavedSearch> searches = const [],
  List<Item> activeItems = const [],
}) {
  final list = <AppNotification>[];
  void add(
    String id,
    NotificationKind kind,
    String title,
    String body,
    String refId,
    DateTime? at,
  ) => list.add(
    AppNotification(
      id: id,
      kind: kind,
      title: title,
      body: body,
      refId: refId,
      at: at,
    ),
  );

  for (final i in myItems) {
    final at = i.updatedAt ?? i.createdAt;
    if (i.status == ItemStatus.active && i.reviewedBy != null) {
      add(
        'item:${i.id}:active',
        NotificationKind.itemActive,
        'İlanın yayınlandı',
        i.title,
        i.id,
        at,
      );
    } else if (i.status == ItemStatus.removed) {
      add(
        'item:${i.id}:removed',
        NotificationKind.itemRemoved,
        'İlanın kaldırıldı',
        i.rejectionReason == null
            ? i.title
            : '${i.title} · ${i.rejectionReason}',
        i.id,
        at,
      );
    } else if (i.status == ItemStatus.rejected) {
      final reason = i.rejectionReason;
      add(
        'item:${i.id}:rejected',
        NotificationKind.itemRejected,
        'İlanın reddedildi',
        reason == null ? i.title : '${i.title} · $reason',
        i.id,
        at,
      );
    }
  }
  for (final c in incomingClaims) {
    if (c.status == ClaimStatus.pending || c.status == ClaimStatus.approved) {
      add(
        'incoming:${c.id}:${c.status.value}',
        NotificationKind.claimReceived,
        c.status == ClaimStatus.pending
            ? 'İlanına talep geldi'
            : 'Gelen talep onaylandı',
        c.itemTitle,
        c.id,
        c.status == ClaimStatus.pending
            ? c.createdAt
            : c.updatedAt ?? c.createdAt,
      );
    }
  }
  for (final c in myClaims) {
    final approved = c.status == ClaimStatus.approved;
    if (approved || c.status == ClaimStatus.rejected) {
      add(
        'claim:${c.id}:${c.status.value}',
        approved
            ? NotificationKind.claimApproved
            : NotificationKind.claimRejected,
        approved ? 'Talebin onaylandı' : 'Talebin reddedildi',
        c.itemTitle,
        c.id,
        c.updatedAt ?? c.createdAt,
      );
    }
  }
  for (final m in matches) {
    add(
      'match:${m.id}',
      NotificationKind.match,
      'Eşleşme önerisi',
      '${m.lostTitle} ↔ ${m.foundTitle}',
      m.id,
      m.createdAt,
    );
  }
  for (final h in handovers) {
    final (kind, title) = switch (h.status) {
      HandoverStatus.scheduled => (
        NotificationKind.handoverScheduled,
        'Teslim planlandı',
      ),
      HandoverStatus.completed => (
        NotificationKind.handoverCompleted,
        'Teslim tamamlandı',
      ),
      HandoverStatus.cancelled => (
        NotificationKind.handoverCancelled,
        'Teslim iptal edildi',
      ),
      HandoverStatus.planning => (null, ''),
    };
    if (kind != null) {
      add(
        'handover:${h.id}:${h.status.value}',
        kind,
        title,
        h.itemTitle,
        h.id,
        h.updatedAt ?? h.createdAt,
      );
    }
  }
  for (final c in conversations) {
    if (c.unreadFor(uid) > 0) {
      add(
        'message:${c.id}:${c.lastMessageAt?.millisecondsSinceEpoch ?? 0}',
        NotificationKind.message,
        'Yeni mesaj',
        '${c.itemTitle} · ${c.lastMessage}',
        c.id,
        c.lastMessageAt,
      );
    }
  }
  for (final i in activeItems) {
    if (i.createdBy != uid && searches.any((s) => s.matches(i))) {
      add(
        'search:${i.id}',
        NotificationKind.savedSearch,
        'Aramanıza uyan ilan',
        i.title,
        i.id,
        i.updatedAt ?? i.createdAt,
      );
    }
  }
  final none = DateTime(0);
  list.sort((a, b) => (b.at ?? none).compareTo(a.at ?? none));
  return list;
}
