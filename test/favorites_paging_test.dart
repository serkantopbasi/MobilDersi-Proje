import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/favorites_provider.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/repositories/favorite_repository.dart';
import 'package:mobil_ders_projesi/screens/items/favorites_screen.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';
import 'package:mobil_ders_projesi/screens/items/items_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/pump_app.dart';

class FakeFavorites implements FavoriteRepository {
  FakeFavorites([List<String> ids = const []]) : ids = [...ids];

  List<String> ids;
  Object? writeError;
  final _out = StreamController<List<String>>.broadcast();

  @override
  Stream<List<String>> watch(String uid) => Stream.multi((c) {
    c.add([...ids]);
    final sub = _out.stream.listen(c.add);
    c.onCancel = sub.cancel;
  });

  @override
  Future<void> add(String uid, String itemId) async {
    if (writeError != null) throw writeError!;
    ids = [itemId, ...ids];
    _out.add([...ids]);
  }

  @override
  Future<void> remove(String uid, String itemId) async {
    if (writeError != null) throw writeError!;
    ids = [...ids]..remove(itemId);
    _out.add([...ids]);
  }
}

List<Item> many(int n, {ItemType type = ItemType.lost}) => [
  for (var i = 0; i < n; i++)
    testItem(id: '${type.name}$i', type: type, title: 'İlan $i'),
];

FavoritesProvider favorites([List<String> ids = const []]) =>
    FavoritesProvider(FakeFavorites(ids))..start('u1');

void main() {
  Future<ItemsProvider> pump(
    WidgetTester t,
    Widget screen,
    FakeItemRepository repo, {
    FavoritesProvider? favs,
    UserRole role = UserRole.user,
    Size size = const Size(400, 900),
    double scale = 1,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.reset);
    final items = ItemsProvider(repo)..start('u1', isStaff: false);
    await t.pumpWidget(
      wrapAll(
        screen,
        FakeAuthProvider()..profile = testUser(role: role),
        items: items,
        favorites: favs,
        textScale: scale,
      ),
    );
    await t.pumpAndSettle();
    return items;
  }

  test('FV-1 favori eklenir, çıkarılır; hata iletisi döner', () async {
    final repo = FakeFavorites();
    final p = FavoritesProvider(repo)..start('u1');
    await pumpEventQueue();
    expect(await p.toggle('a'), isNull);
    await pumpEventQueue();
    expect(p.contains('a'), isTrue);
    expect(await p.toggle('a'), isNull);
    await pumpEventQueue();
    expect(p.contains('a'), isFalse);
    repo.writeError = Exception('x');
    expect(await p.toggle('a'), isNotNull);
  });

  testWidgets('FV-2 detayda kalp başkasının yayındaki ilanında', (t) async {
    final favs = favorites();
    await pump(
      t,
      const ItemDetailScreen(itemId: 'a'),
      FakeItemRepository(
        active: [testItem(id: 'a', createdBy: 'u2')],
      ),
      favs: favs,
    );
    await t.tap(find.byTooltip('Favorilere ekle'));
    await t.pumpAndSettle();
    expect(find.byTooltip('Favorilerden çıkar'), findsOneWidget);
    expect(favs.ids, ['a']);
  });

  testWidgets('FV-2b kendi ilanında ve izleyicide kalp yok', (t) async {
    await pump(
      t,
      const ItemDetailScreen(itemId: 'a'),
      FakeItemRepository(active: [testItem(id: 'a')]),
      favs: favorites(),
    );
    expect(find.byTooltip('Favorilere ekle'), findsNothing);
    await pump(
      t,
      const ItemDetailScreen(itemId: 'a'),
      FakeItemRepository(
        active: [testItem(id: 'a', createdBy: 'u2')],
      ),
      favs: favorites(),
      role: UserRole.viewer,
    );
    expect(find.byTooltip('Favorilere ekle'), findsNothing);
  });

  testWidgets('FV-3 liste; görüntülenemeyen ilan çıkarılabilir', (t) async {
    final favs = favorites(['a', 'yok']);
    await pump(
      t,
      const FavoritesScreen(),
      FakeItemRepository(
        active: [testItem(id: 'a', createdBy: 'u2', title: 'Mavi çanta')],
      ),
      favs: favs,
    );
    expect(find.text('Mavi çanta'), findsOneWidget);
    expect(find.text('İlan artık görüntülenemiyor'), findsOneWidget);
    await t.tap(find.byTooltip('Favorilerden çıkar'));
    await t.pumpAndSettle();
    expect(favs.ids, ['a']);
    expect(find.text('İlan artık görüntülenemiyor'), findsNothing);
  });

  testWidgets('FV-4 küçük ekran ×2 taşma yok', (t) async {
    await pump(
      t,
      const FavoritesScreen(),
      FakeItemRepository(
        active: [testItem(id: 'a', createdBy: 'u2')],
      ),
      favs: favorites(['a', 'yok']),
      size: const Size(360, 640),
      scale: 2,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('VS-1 ilk sayfa 20; devamı sunucudan istenir', (t) async {
    final repo = FakeItemRepository(active: many(45));
    final items = await pump(t, const ItemsScreen(), repo);
    expect(repo.activeLimits, [(ItemType.lost, 20), (ItemType.found, 20)]);
    expect(items.activeItems.length, 20);
    expect(find.text('Kayıp (45)'), findsOneWidget);
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    final button = find.text('Daha fazla göster (25)');
    await t.scrollUntilVisible(button, 600, scrollable: list);
    await t.ensureVisible(button);
    await t.pumpAndSettle();
    await t.tap(button);
    await t.pumpAndSettle();
    expect(repo.activeLimits.last, (ItemType.lost, 40));
    expect(items.activeItems.length, 40);
  });

  test('VS-2 aramada ve yakınlıkta tümü, temizlenince sayfalı', () async {
    final repo = FakeItemRepository(active: many(45));
    final items = ItemsProvider(repo)..start('u1', isStaff: false);
    await pumpEventQueue();
    items.setQuery('ilan 44');
    await pumpEventQueue();
    expect(items.filtered(ItemType.lost).map((i) => i.id), ['lost44']);
    expect(items.hasMore(ItemType.lost), isFalse);
    items.clearFilters();
    await pumpEventQueue();
    expect(items.activeItems.length, 20);
    items.setNearby(true);
    await pumpEventQueue();
    expect(items.activeItems.length, 45);
    items.dispose();
  });

  test('VS-3 ana sayfa sayısı sunucu sayımıdır', () async {
    final items = ItemsProvider(
      FakeItemRepository(
        active: [
          ...many(30),
          ...many(25, type: ItemType.found),
        ],
      ),
    )..start('u1', isStaff: false);
    await pumpEventQueue();
    expect(items.countOf(ItemType.lost), 30);
    expect(items.activeCount, 55);
    expect((await items.allActive()).length, 55);
    items.dispose();
  });

  testWidgets('VS-4 sayfada olmayan ilanın detayı açılır', (t) async {
    await pump(
      t,
      const ItemDetailScreen(itemId: 'lost30'),
      FakeItemRepository(active: many(45)),
    );
    expect(find.text('İlan 30'), findsOneWidget);
  });

  test('FV-5 ve VS-5 kural ve indeksler yerinde', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('match /favorites/{fid}'));
    expect(rules, contains('allow read: if isModerator();'));
    final indexes = File('firestore.indexes.json').readAsStringSync();
    expect(indexes, contains('"expiresAt"'));
  });
}
