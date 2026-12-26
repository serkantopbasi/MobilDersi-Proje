import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';
import 'package:mobil_ders_projesi/screens/items/items_screen.dart';
import 'package:mobil_ders_projesi/screens/items/my_items_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/pump_app.dart';

/// Yeniden yayınlama ve 20'şerli sayfalama — docs/modules/items.md.
void main() {
  final past = DateTime.now().subtract(const Duration(days: 1));

  Item expired({String id = 'e1', String owner = 'u1'}) =>
      testItem(id: id, createdBy: owner, expiresAt: past);

  List<Item> many(int n) => [
    for (var i = 0; i < n; i++) testItem(id: 'i$i', title: 'İlan $i'),
  ];

  Future<ItemsProvider> start(FakeItemRepository repo) async {
    final p = ItemsProvider(repo)..start('u1', isStaff: false);
    await Future<void>.delayed(Duration.zero);
    return p;
  }

  test(
    'YS-1 yalnız süresi dolmuş yayın, bekleyen sınırı içinde yenilenir',
    () async {
      final repo = FakeItemRepository();
      final p = await start(repo);
      expect(await p.renew(expired()), isTrue);
      expect(await p.renew(testItem()), isFalse);
      expect(
        await p.renew(testItem(status: ItemStatus.closed, expiresAt: past)),
        isFalse,
      );
      expect(repo.renewed, ['e1']);
      p.dispose();

      final full = await start(
        FakeItemRepository(
          mine: [
            for (var i = 0; i < 5; i++)
              testItem(id: 'p$i', status: ItemStatus.pending),
          ],
        ),
      );
      expect(await full.renew(expired()), isFalse);
      expect(full.error, contains('onay bekleyen'));
      full.dispose();
    },
  );

  Future<void> pump(
    WidgetTester t,
    Widget screen,
    FakeItemRepository repo, {
    String uid = 'u1',
    Size size = const Size(800, 1200),
    double scale = 1,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final p = (await t.runAsync(() => start(repo)))!;
    await t.pumpWidget(
      wrapAll(
        screen,
        FakeAuthProvider()..profile = testUser(uid: uid),
        items: p,
        textScale: scale,
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('YS-2 sahibi onaylayınca yeniden onaya gönderir', (t) async {
    final repo = FakeItemRepository(mine: [expired()]);
    await pump(t, const ItemDetailScreen(itemId: 'e1'), repo);
    await t.ensureVisible(find.text('Yeniden yayınla'));
    await t.tap(find.text('Yeniden yayınla'));
    await t.pumpAndSettle();
    await t.tap(find.text('Onaya gönder'));
    await t.pumpAndSettle();
    expect(repo.renewed, ['e1']);
    expect(find.text('İlanınız onaya gönderildi.'), findsOneWidget);
  });

  testWidgets('YS-2b süresi dolmamışta ve başkasının ilanında düğme yok', (
    t,
  ) async {
    await pump(
      t,
      const ItemDetailScreen(itemId: 'i1'),
      FakeItemRepository(mine: [testItem()]),
    );
    expect(find.text('Yeniden yayınla'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await pump(
      t,
      const ItemDetailScreen(itemId: 'e1'),
      FakeItemRepository(active: [expired(owner: 'u9')]),
    );
    expect(find.text('Yeniden yayınla'), findsNothing);
  });

  Future<void> loadMore(WidgetTester t, String label) async {
    await t.scrollUntilVisible(
      find.text(label),
      600,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.ensureVisible(find.text(label));
    await t.pumpAndSettle();
    await t.tap(find.text(label));
    await t.pumpAndSettle();
  }

  testWidgets('YS-3 İlanlar 20 gösterir; devamı ve aramada ilk sayfa', (
    t,
  ) async {
    await pump(t, const ItemsScreen(), FakeItemRepository(active: many(45)));
    await loadMore(t, 'Daha fazla göster (25)');
    await t.scrollUntilVisible(
      find.text('Daha fazla göster (5)'),
      600,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.enterText(find.byType(TextField), 'İlan');
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Daha fazla göster (25)'),
      600,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  });

  testWidgets('YS-4 İlanlarım sayfalanır', (t) async {
    await pump(t, const MyItemsScreen(), FakeItemRepository(mine: many(21)));
    await loadMore(t, 'Daha fazla göster (1)');
    expect(find.textContaining('Daha fazla göster'), findsNothing);
    await t.scrollUntilVisible(find.text('İlan 20'), 300);
  });

  testWidgets('YS-4b küçük ekran ×2 taşma yok', (t) async {
    await pump(
      t,
      const MyItemsScreen(),
      FakeItemRepository(mine: many(21)),
      size: const Size(360, 640),
      scale: 2,
    );
    await loadMore(t, 'Daha fazla göster (1)');
    expect(t.takeException(), isNull);
  });

  test('YS-5 kuralda yenileme yalnız süresi dolmuş yayında', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('ownerRenewsItem()'));
    expect(rules, contains('resource.data.expiresAt < request.time'));
  });
}
