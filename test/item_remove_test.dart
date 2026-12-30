import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_notification.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';
import 'package:mobil_ders_projesi/screens/items/my_items_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/pump_app.dart';

Item removedItem() => Item(
  id: 'x',
  type: ItemType.lost,
  status: ItemStatus.removed,
  title: 'Siyah cüzdan',
  description: 'İçinde kartlar var, siyah deri cüzdan.',
  categoryId: 'cuzdan',
  categoryName: 'Cüzdan',
  districtId: 'kale',
  districtName: 'Kale',
  eventDate: DateTime(2026, 12, 10),
  createdBy: 'u1',
  expiresAt: DateTime.now().add(const Duration(days: 30)),
  createdAt: DateTime(2026, 12, 11),
  rejectionReason: 'Kurala aykırı ilan',
);

void main() {
  Future<void> pump(
    WidgetTester t,
    Widget screen,
    FakeItemRepository repo, {
    UserRole role = UserRole.moderator,
    String uid = 'u1',
    Size size = const Size(400, 1400),
    double scale = 1,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.reset);
    final items = ItemsProvider(repo)
      ..start(uid, isStaff: role == UserRole.moderator);
    await t.pumpWidget(
      wrapAll(
        screen,
        FakeAuthProvider()..profile = testUser(role: role, uid: uid),
        items: items,
        textScale: scale,
      ),
    );
    await t.pumpAndSettle();
  }

  FakeItemRepository others() => FakeItemRepository(
    active: [testItem(id: 'a', createdBy: 'u2')],
  );

  test('MD-T10 gerekçe zorunlu ve sadeleştirilir', () async {
    final repo = others();
    final p = ItemsProvider(repo);
    expect(await p.remove('a', 'u1', 'ab'), isFalse);
    expect(p.error, isNotNull);
    expect(repo.removed, isEmpty);
    expect(await p.remove('a', 'u1', '  Sahte   ilan '), isTrue);
    expect(repo.removed, [('a', 'u1', 'Sahte ilan')]);
  });

  testWidgets('MD-T11 düğme yalnız ekibe ve başkasının ilanında', (t) async {
    const screen = ItemDetailScreen(itemId: 'a');
    await pump(t, screen, others());
    expect(find.text('Yayından kaldır'), findsOneWidget);
    await pump(t, screen, others(), role: UserRole.user);
    expect(find.text('Yayından kaldır'), findsNothing);
    await pump(t, screen, FakeItemRepository(active: [testItem(id: 'a')]));
    expect(find.text('Yayından kaldır'), findsNothing);
  });

  testWidgets('MD-T12 gerekçe penceresi ve kaldırma', (t) async {
    final repo = others();
    await pump(t, const ItemDetailScreen(itemId: 'a'), repo);
    await t.ensureVisible(find.text('Yayından kaldır'));
    await t.tap(find.text('Yayından kaldır'));
    await t.pumpAndSettle();
    await t.tap(find.text('Kaldır'));
    await t.pumpAndSettle();
    expect(repo.removed, isEmpty);
    expect(find.text('Gerekçe gerekli.'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'Kurala aykırı');
    await t.tap(find.text('Kaldır'));
    await t.pumpAndSettle();
    expect(repo.removed, [('a', 'u1', 'Kurala aykırı')]);
  });

  testWidgets('MD-T13 sahibi gerekçeyi detayda ve kartta görür', (t) async {
    final repo = FakeItemRepository(mine: [removedItem()]);
    await pump(
      t,
      const ItemDetailScreen(itemId: 'x'),
      repo,
      role: UserRole.user,
    );
    expect(find.text('Kaldırma gerekçesi: Kurala aykırı ilan'), findsOneWidget);
    expect(find.text('Düzenle'), findsNothing);
    await pump(t, const MyItemsScreen(), repo, role: UserRole.user);
    expect(find.text('Kaldırma nedeni: Kurala aykırı ilan'), findsOneWidget);
  });

  test('MD-T13b bildirim gerekçeyi taşır', () {
    final list = buildNotifications(uid: 'u1', myItems: [removedItem()]);
    expect(list.single.title, 'İlanın kaldırıldı');
    expect(list.single.body, 'Siyah cüzdan · Kurala aykırı ilan');
  });

  testWidgets('MD-T14 küçük ekran ×2 taşma yok', (t) async {
    await pump(
      t,
      const ItemDetailScreen(itemId: 'a'),
      others(),
      size: const Size(360, 640),
      scale: 2,
    );
    expect(t.takeException(), isNull);
  });
}
