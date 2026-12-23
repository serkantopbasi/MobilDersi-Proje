import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/role_access.dart';
import 'package:mobil_ders_projesi/models/app_notification.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/message_models.dart';
import 'package:mobil_ders_projesi/providers/claims_provider.dart';
import 'package:mobil_ders_projesi/providers/notifications_provider.dart';
import 'package:mobil_ders_projesi/screens/claims/claims_screen.dart';
import 'package:mobil_ders_projesi/screens/notifications/notifications_screen.dart';
import 'package:mobil_ders_projesi/widgets/floating_nav_bar.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_claim_repositories.dart';
import 'helpers/fake_notification_repository.dart';
import 'helpers/pump_app.dart';

Future<(NotificationsProvider, FakeNotificationRepository)> pump(
  WidgetTester t,
  Widget screen, {
  List<Claim> mine = const [],
  Set<String> read = const {},
  double scale = 1,
  Size size = const Size(800, 1600),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = FakeNotificationRepository(read: read);
  final provider = NotificationsProvider(repo)..start('u2');
  final claims = ClaimsProvider(
    FakeClaimRepository(mine: mine),
    FakeMatchRepository(),
    FakeHandoverRepository(),
  )..start('u2', isStaff: false);
  await t.pumpWidget(
    wrapAll(
      screen,
      FakeAuthProvider()..profile = testUser(uid: 'u2'),
      claims: claims,
      notifications: provider,
      textScale: scale,
    ),
  );
  await t.pumpAndSettle();
  return (provider, repo);
}

final approved = testClaim(status: ClaimStatus.approved, itemTitle: 'Cüzdan');
const approvedId = 'claim:i1_u2:approved';

void main() {
  test('MS-20 üretim kuralları: hangi kayıt bildirim olur, yeni üstte', () {
    final list = buildNotifications(
      uid: 'u2',
      myItems: [
        testItem(id: 'p', status: ItemStatus.pending),
        testItem(
          id: 'r',
          status: ItemStatus.rejected,
          rejectionReason: 'Eksik bilgi',
          createdAt: DateTime(2026, 12, 1),
        ),
      ],
      myClaims: [
        testClaim(id: 'bekleyen'),
        testClaim(
          id: 'red',
          status: ClaimStatus.rejected,
          createdAt: DateTime(2026, 12, 3),
        ),
      ],
      incomingClaims: [
        testClaim(id: 'gelen', createdAt: DateTime(2026, 12, 2)),
      ],
      handovers: [
        testHandover(id: 'plan'),
        testHandover(id: 'iptal', status: HandoverStatus.cancelled),
      ],
      conversations: [
        const Conversation(
          id: 'okunmus',
          itemId: 'i1',
          itemTitle: 'x',
          participantIds: ['u1', 'u2'],
        ),
      ],
    );
    expect(list.map((n) => n.id), [
      'handover:iptal:cancelled',
      'claim:red:rejected',
      'incoming:gelen:pending',
      'item:r:rejected',
    ]);
    expect(list.last.body, contains('Eksik bilgi'));
  });

  test('MS-21 okundu yazımı; eski kimlik atılır; hata geri alır', () async {
    final repo = FakeNotificationRepository(read: {'eski'});
    final p = NotificationsProvider(repo)..start('u2');
    await Future<void>.value();
    final list = buildNotifications(uid: 'u2', myClaims: [approved]);
    expect(p.unreadCount(list), 1);
    await p.markRead([approvedId], list);
    expect(repo.saved.single, [approvedId]);
    expect(p.unreadCount(list), 0);

    final failing = FakeNotificationRepository()..saveError = Exception('x');
    final q = NotificationsProvider(failing)..start('u2');
    await Future<void>.value();
    await q.markRead([approvedId], list);
    expect(q.unreadCount(list), 1);
    expect(q.error, isNotNull);
  });

  testWidgets('MS-22 boş durum', (t) async {
    await pump(t, const NotificationsScreen());
    expect(find.text('Henüz bildirim yok.'), findsOneWidget);
  });

  testWidgets('MS-22b okunmamış noktası; dokununca okundu ve ekran açılır', (
    t,
  ) async {
    final (_, repo) = await pump(
      t,
      const NotificationsScreen(),
      mine: [approved],
    );
    expect(find.byIcon(Icons.circle), findsOneWidget);
    await t.tap(find.text('Talebin onaylandı'));
    await t.pumpAndSettle();
    expect(find.byType(ClaimsScreen), findsOneWidget);
    expect(repo.saved.single, [approvedId]);
  });

  testWidgets('MS-22c tümünü okundu işaretle', (t) async {
    final (_, repo) = await pump(
      t,
      const NotificationsScreen(),
      mine: [approved],
    );
    await t.tap(find.byTooltip('Tümünü okundu işaretle'));
    await t.pumpAndSettle();
    expect(repo.saved.single, [approvedId]);
    expect(find.byTooltip('Tümünü okundu işaretle'), findsNothing);
    expect(find.byIcon(Icons.circle), findsNothing);
  });

  testWidgets('MS-23 alt çubukta okunmamış sayısı; okununca kalkar', (t) async {
    final bar = Scaffold(
      bottomNavigationBar: FloatingNavBar(
        selectedIndex: 0,
        onSelected: (_) {},
        tabs: const StaticRoleAccess().tabsFor(testUser().role),
      ),
    );
    await pump(t, bar, mine: [approved]);
    expect(find.byType(Badge), findsOneWidget);
    await pump(t, bar, mine: [approved], read: {approvedId});
    expect(find.byType(Badge), findsNothing);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(360, 640), 2.0),
  ]) {
    testWidgets('MS-24 taşma yok $size ×$scale', (t) async {
      await pump(
        t,
        const NotificationsScreen(),
        mine: [
          testClaim(
            status: ClaimStatus.approved,
            itemTitle: 'Çok uzun eşya başlığı ' * 4,
          ),
        ],
        size: size,
        scale: scale,
      );
      expect(t.takeException(), isNull);
    });
  }
}
