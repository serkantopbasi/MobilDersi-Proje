import 'package:flutter/material.dart';
import 'package:mobil_ders_projesi/core/app_theme.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/providers/chat_reports_provider.dart';
import 'package:mobil_ders_projesi/providers/auth_provider.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/providers/claims_provider.dart';
import 'package:mobil_ders_projesi/providers/favorites_provider.dart';
import 'package:mobil_ders_projesi/core/geo.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/live_share_provider.dart';
import 'package:mobil_ders_projesi/providers/location_provider.dart';
import 'package:mobil_ders_projesi/providers/messages_provider.dart';
import 'package:mobil_ders_projesi/providers/notifications_provider.dart';
import 'package:mobil_ders_projesi/providers/photo_provider.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/providers/reports_provider.dart';
import 'package:mobil_ders_projesi/repositories/contact_repository.dart';
import 'package:mobil_ders_projesi/services/voice_service.dart';
import 'package:provider/provider.dart';

import 'fake_auth_provider.dart';
import 'fake_chat_repository.dart';
import 'fake_claim_repositories.dart';
import 'fake_item_repository.dart';
import 'fake_location.dart';
import 'fake_notification_repository.dart';
import 'fake_photos.dart';
import 'fake_reference_repository.dart';

AppUser testUser({
  UserRole role = UserRole.user,
  String name = 'Ayşe Yılmaz',
  bool blocked = false,
  String uid = 'u1',
}) =>
    AppUser(
      uid: uid,
      email: 'ayse@example.com',
      displayName: name,
      role: role,
      isBlocked: blocked,
    );

/// [home]'u sahte provider ile sarar. `textScale` büyük yazı testleri içindir.
Widget wrap(Widget home, FakeAuthProvider auth, {double textScale = 1}) {
  return ChangeNotifierProvider<AuthProvider>.value(
    value: auth,
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );
}

/// Hem oturum hem referans veri sağlayıcısıyla sarar.
Widget wrapRef(Widget home, FakeAuthProvider auth, ReferenceProvider ref,
    {double textScale = 1}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<ReferenceProvider>.value(value: ref),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );
}

/// Üç sağlayıcıyla da sarar (oturum, referans veri, ilan). Verilmeyenler boş sahtelerdir;
/// akışlar `start()` çağrılmadıkça açılmaz.
Widget wrapAll(Widget home, FakeAuthProvider auth,
    {ReportsProvider? reports,
    ChatReportsProvider? chatReports,
    ReferenceProvider? ref,
    ItemsProvider? items,
    ClaimsProvider? claims,
    LocationProvider? location,
    LiveShareProvider? live,
    PhotoProvider? photos,
    MessagesProvider? messages,
    VoiceRecorder? recorder,
    VoicePlayer? player,
    NotificationsProvider? notifications,
    ContactRepository? contacts,
    FavoritesProvider? favorites,
    double textScale = 1}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      Provider<VoiceRecorder?>.value(value: recorder),
      Provider<ContactRepository?>.value(value: contacts),
      ChangeNotifierProvider<FavoritesProvider?>.value(value: favorites),
      ChangeNotifierProvider<VoicePlayer?>.value(value: player),
      ChangeNotifierProvider<NotificationsProvider>.value(
          value: notifications ??
              NotificationsProvider(FakeNotificationRepository())),
      ChangeNotifierProvider<MessagesProvider>.value(
          value: messages ?? MessagesProvider(FakeChatRepository())),
      ChangeNotifierProvider<ReferenceProvider>.value(
          value: ref ?? ReferenceProvider(FakeReferenceRepository())),
      ChangeNotifierProvider<ItemsProvider>.value(
          value: items ?? ItemsProvider(FakeItemRepository())),
      ChangeNotifierProvider<ClaimsProvider>.value(
          value: claims ??
              ClaimsProvider(FakeClaimRepository(), FakeMatchRepository(),
                  FakeHandoverRepository())),
      if (reports != null)
        ChangeNotifierProvider<ReportsProvider>.value(value: reports),
      if (chatReports != null)
        ChangeNotifierProvider<ChatReportsProvider>.value(value: chatReports),
      ChangeNotifierProvider<PhotoProvider>.value(
          value: photos ?? PhotoProvider(FakePhotoRepository(), FakePhotoPicker())),
      ChangeNotifierProvider<LocationProvider>.value(
          value: location ?? LocationProvider(FakeLocationService())),
      ChangeNotifierProvider<LiveShareProvider>.value(
          value: live ??
              LiveShareProvider(FakeLiveLocationRepository(), FakeLocationService())),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );
}

/// Test için hazır ilan.
Item testItem({
  String id = 'i1',
  ItemType type = ItemType.lost,
  ItemStatus status = ItemStatus.active,
  String title = 'Siyah cüzdan',
  String description = 'İçinde kartlar var, siyah deri cüzdan.',
  String categoryId = 'cuzdan',
  String categoryName = 'Cüzdan',
  String districtId = 'kale',
  String districtName = 'Kale',
  String? neighborhoodId,
  DateTime? eventDate,
  String? note,
  String createdBy = 'u1',
  DateTime? expiresAt,
  DateTime? createdAt,
  String? rejectionReason,
  GeoPos? location,
  int photoCount = 0,
}) =>
    Item(
      id: id,
      type: type,
      status: status,
      title: title,
      description: description,
      categoryId: categoryId,
      categoryName: categoryName,
      districtId: districtId,
      districtName: districtName,
      neighborhoodId: neighborhoodId,
      eventDate: eventDate ?? DateTime(2026, 12, 10),
      currentLocationNote: note,
      createdBy: createdBy,
      expiresAt: expiresAt ?? DateTime.now().add(const Duration(days: 30)),
      createdAt: createdAt ?? DateTime(2026, 12, 11),
      rejectionReason: rejectionReason,
      location: location,
      photoCount: photoCount,
    );

/// Test için hazır talep.
Claim testClaim({
  String id = 'i1_u2',
  String itemId = 'i1',
  String itemTitle = 'Bulunan cüzdan',
  String itemOwnerId = 'u1',
  String claimantId = 'u2',
  String claimantName = 'Mehmet Kaya',
  String evidence = 'İçinde mavi bir anahtarlık var.',
  ClaimStatus status = ClaimStatus.pending,
  String? finderNote,
  String? decisionNote,
  DateTime? createdAt,
}) =>
    Claim(
      id: id,
      itemId: itemId,
      itemTitle: itemTitle,
      itemOwnerId: itemOwnerId,
      claimantId: claimantId,
      claimantName: claimantName,
      evidence: evidence,
      status: status,
      finderNote: finderNote,
      decisionNote: decisionNote,
      createdAt: createdAt ?? DateTime(2026, 12, 12),
    );

/// Test için hazır teslim (bulan `u1`, sahibi `u2`).
Handover testHandover({
  String id = 'i1_u2',
  HandoverStatus status = HandoverStatus.planning,
  HandoverMethod? method,
  String? pointId,
  String? pointName,
  DateTime? scheduledAt,
  bool directApproved = false,
  bool finderConfirmed = false,
  bool ownerConfirmed = false,
  String finderId = 'u1',
  String ownerId = 'u2',
}) =>
    Handover(
      id: id,
      claimId: id,
      itemId: 'i1',
      itemTitle: 'Bulunan cüzdan',
      finderId: finderId,
      ownerId: ownerId,
      method: method,
      dropOffPointId: pointId,
      dropOffPointName: pointName,
      scheduledAt: scheduledAt,
      status: status,
      directApproved: directApproved,
      finderConfirmed: finderConfirmed,
      ownerConfirmed: ownerConfirmed,
      createdAt: DateTime(2026, 12, 13),
    );

/// Test için hazır eşleşme.
ItemMatch testMatch({
  String id = 'l1_f1',
  int score = 85,
  MatchStatus status = MatchStatus.suggested,
  String lostOwnerId = 'u1',
}) =>
    ItemMatch(
      id: id,
      lostItemId: 'l1',
      foundItemId: 'f1',
      lostOwnerId: lostOwnerId,
      foundOwnerId: 'u3',
      lostTitle: 'Siyah cüzdan',
      foundTitle: 'Bulunan cüzdan',
      score: score,
      reasons: const ['category', 'district', 'date'],
      status: status,
      createdAt: DateTime(2026, 12, 12),
    );
