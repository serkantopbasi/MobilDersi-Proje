import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/role_access.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/screens/home/dashboard_screen.dart';
import 'package:mobil_ders_projesi/screens/home/home_sections.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/pump_app.dart';

Item _i(String id, ItemType type, String title, DateTime created,
        {ItemStatus status = ItemStatus.active, DateTime? expires}) =>
    testItem(
        id: id,
        type: type,
        title: title,
        status: status,
        createdAt: created,
        expiresAt: expires);

void main() {
  final base = DateTime(2026, 12, 1);

  Future<ItemsProvider> pump(WidgetTester t,
      {UserRole role = UserRole.user,
      bool guest = false,
      List<Item>? active,
      void Function(AppTab)? onTab,
      double scale = 1,
      Size size = const Size(800, 3200)}) async {
    final repo = FakeItemRepository(
        active: active ??
            [
              _i('a', ItemType.lost, 'Eski cüzdan', base),
              _i('b', ItemType.found, 'Orta anahtar', base.add(const Duration(days: 2))),
              _i('c', ItemType.lost, 'Yeni telefon', base.add(const Duration(days: 5))),
            ]);
    // Sahte akış eşzamanlı yayar; testWidgets içinde gerçek Future.delayed beklenmez.
    final items = ItemsProvider(repo)..startGuest();
    final auth = guest
        ? (FakeAuthProvider()..isGuest = true)
        : (FakeAuthProvider()..profile = testUser(role: role));
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(wrapAll(DashboardScreen(onOpenTab: onTab ?? (_) {}), auth,
        items: items, textScale: scale));
    await t.pumpAndSettle();
    return items;
  }

  test('H-1 ItemsProvider: activeCount, countOf, recent sırası ve sınırı', () async {
    final repo = FakeItemRepository(active: [
      _i('a', ItemType.lost, 'A', base),
      _i('b', ItemType.found, 'B', base.add(const Duration(days: 1))),
      _i('c', ItemType.lost, 'C', base.add(const Duration(days: 2))),
      _i('d', ItemType.lost, 'D', base.add(const Duration(days: 3))),
      _i('x', ItemType.lost, 'Süresi dolmuş', base.add(const Duration(days: 9)),
          expires: DateTime(2020)),
    ]);
    final p = ItemsProvider(repo)..startGuest();
    await Future<void>.delayed(Duration.zero);
    expect(p.activeCount, 4);
    expect(p.countOf(ItemType.lost), 3);
    expect(p.countOf(ItemType.found), 1);
    expect(p.recent().map((i) => i.id), ['d', 'c', 'b']);
    expect(p.recent(1).map((i) => i.id), ['d']);
    p.dispose();
  });

  testWidgets('H-2 istatistikler gerçek veriyi gösterir (3 / 2 / 1)', (t) async {
    await pump(t);
    // "Kayıp"/"Bulunan" ilan kartı etiketlerinde de geçer; etiketler bu yüzden findsWidgets.
    expect(find.text('Yayında'), findsOneWidget);
    expect(find.text('Kayıp'), findsWidgets);
    expect(find.text('Bulunan'), findsWidgets);
    // Adım numaraları ("1/2/3") da ekranda olduğundan yalnız istatistik şeridinde aranır.
    for (final v in ['3', '2', '1']) {
      expect(find.descendant(of: find.byType(HomeStats), matching: find.text(v)),
          findsOneWidget,
          reason: v);
    }
  });

  testWidgets('H-3 yüklenirken istatistik "–", iskelet kartlar görünür', (t) async {
    final gate = Completer<void>();
    final repo = FakeItemRepository(active: [_i('a', ItemType.lost, 'A', base)])
      ..streamGate = gate;
    final items = ItemsProvider(repo)..startGuest();
    t.view.physicalSize = const Size(800, 3200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(wrapAll(DashboardScreen(onOpenTab: (_) {}),
        FakeAuthProvider()..profile = testUser(), items: items));
    await t.pump();
    expect(items.loading, isTrue);
    expect(find.text('–'), findsNWidgets(3));
    expect(find.text('Son ilanlar'), findsOneWidget);
    gate.complete();
    await t.pumpAndSettle();
    expect(find.text('–'), findsNothing);
  });

  testWidgets('H-4 son ilanlar: en yeni 3, "Tümünü gör" ve ilana dokunma', (t) async {
    AppTab? opened;
    await pump(t, onTab: (tab) => opened = tab);
    expect(find.text('Yeni telefon'), findsOneWidget);
    expect(find.text('Orta anahtar'), findsOneWidget);
    expect(find.text('Eski cüzdan'), findsOneWidget);
    await t.ensureVisible(find.text('Tümünü gör'));
    await t.tap(find.text('Tümünü gör'));
    expect(opened, AppTab.items);
    await t.ensureVisible(find.text('Yeni telefon'));
    await t.tap(find.text('Yeni telefon'));
    await t.pumpAndSettle();
    expect(find.byType(ItemDetailScreen), findsOneWidget);
  });

  testWidgets('H-5 ilan yoksa boş kart', (t) async {
    await pump(t, active: const []);
    expect(find.text('Henüz yayında ilan yok.'), findsOneWidget);
  });

  testWidgets('H-6 arama hapı İlanlar sekmesini ister', (t) async {
    AppTab? opened;
    await pump(t, onTab: (tab) => opened = tab);
    await t.tap(find.text('Kayıp ya da bulunan eşya ara…'));
    expect(opened, AppTab.items);
  });

  for (final r in UserRole.values) {
    testWidgets('H-7 "Nasıl çalışır?" ${r.name}', (t) async {
      await pump(t, role: r);
      final staff = r == UserRole.moderator || r == UserRole.admin;
      expect(find.text('Nasıl çalışır?'), staff ? findsNothing : findsOneWidget);
      if (!staff) {
        for (final s in ['Bildir', 'Eşleş', 'Teslim et']) {
          expect(find.text(s), findsOneWidget);
        }
      }
    });
  }

  testWidgets('H-8 davet: yazı kaybolunca davet AppBar ikonunda kalır', (t) async {
    await pump(t, guest: true); // pumpAndSettle: yazı kayıp oldu
    expect(find.text('Hoş geldin'), findsOneWidget);
    expect(find.text('Aramıza katıl'), findsNothing);
    expect(find.byTooltip('Giriş yap veya kayıt ol'), findsOneWidget);
    await t.tap(find.byTooltip('Giriş yap veya kayıt ol'));
    await t.pumpAndSettle();
    expect(find.text('Aramıza katıl'), findsOneWidget);
    expect(find.text('Giriş yap'), findsOneWidget);
    expect(find.text('Kayıt ol'), findsOneWidget);
  });

  testWidgets('H-8b oturumlu kullanıcıda davet de ikon da yok', (t) async {
    await pump(t, role: UserRole.user);
    expect(find.text('Aramıza katıl'), findsNothing);
    expect(find.byTooltip('Giriş yap veya kayıt ol'), findsNothing);
  });

  for (final guest in [false, true]) {
    for (final r in UserRole.values) {
      for (final (size, scale) in [
        (const Size(320, 568), 1.0),
        (const Size(360, 640), 2.0),
      ]) {
        if (guest && r != UserRole.user) continue;
        testWidgets('H-9 taşma yok: ${guest ? 'misafir' : r.name} $size ×$scale', (t) async {
          await pump(t, role: r, guest: guest, scale: scale, size: size);
          expect(t.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('H-10 tek "Bulan Var" metni (üst çubuk)', (t) async {
    await pump(t);
    expect(find.text('Bulan Var'), findsOneWidget);
  });
}
