import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/screens/items/items_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/pump_app.dart';

/// Tarih aralığı filtresi (US-14). Şartname: `docs/modules/items.md`.
void main() {
  final today = DateUtils.dateOnly(DateTime.now());
  DateTime ago(int days) => DateTime(today.year, today.month, today.day - days);

  List<Item> items() => [
    testItem(id: 'a', title: 'Bugünkü', eventDate: today),
    testItem(
      id: 'b',
      title: 'Beş gün',
      // Gün içi saat uçları dışarıda bırakmamalı.
      eventDate: ago(5).add(const Duration(hours: 23)),
    ),
    testItem(id: 'c', title: 'On gün', eventDate: ago(10)),
  ];

  Future<ItemsProvider> provider() async {
    final p = ItemsProvider(FakeItemRepository(active: items()))..startGuest();
    await Future<void>.delayed(Duration.zero);
    return p;
  }

  List<String> ids(ItemsProvider p) => [
    for (final i in p.filtered(ItemType.lost)) i.id,
  ];

  test('DF-T1 uç günler dahil, tek gün seçilebilir', () async {
    final p = await provider();
    p.setFilters(from: ago(5), to: today);
    expect(ids(p), ['a', 'b']);
    p.setFilters(from: ago(10), to: ago(5));
    expect(ids(p), ['b', 'c']);
    p.setFilters(from: ago(5), to: ago(5));
    expect(ids(p), ['b']);
    p.dispose();
  });

  test(
    'DF-T2 diğer filtrelerle birlikte; sayaç, temizleme, yeniden dene',
    () async {
      final p = await provider();
      p.setFilters(category: 'cuzdan', from: ago(5), to: today);
      p.setQuery('beş');
      expect(p.activeFilterCount, 2);
      expect(ids(p), ['b']);
      p.restart();
      await Future<void>.delayed(Duration.zero);
      expect((p.dateFrom, p.dateTo), (ago(5), today));
      p.clearFilters();
      expect((p.dateFrom, p.activeFilterCount), (null, 0));
      p.setFilters(from: ago(5), to: today);
      p.stop();
      expect(p.dateFrom, isNull);
      p.dispose();
    },
  );

  Future<ItemsProvider> pump(
    WidgetTester t, {
    double scale = 1,
    Size size = const Size(800, 1600),
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final p = await t.runAsync(provider);
    await t.pumpWidget(
      wrapAll(
        const ItemsScreen(),
        FakeAuthProvider()..profile = testUser(),
        items: p,
        textScale: scale,
      ),
    );
    await t.pumpAndSettle();
    return p!;
  }

  testWidgets('DF-T3 alt sayfadan aralık seçme, çip ve kaldırma', (t) async {
    final p = await pump(t);
    await t.tap(find.byIcon(Icons.tune));
    await t.pumpAndSettle();
    await t.tap(find.text('Tüm tarihler'));
    await t.pumpAndSettle();
    // Aynı güne iki dokunuş: tek günlük aralık (bugün).
    final day = find.text('${today.day}').last;
    await t.ensureVisible(day);
    await t.tap(day);
    await t.pumpAndSettle();
    await t.tap(day);
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    await t.tap(find.text('Uygula'));
    await t.pumpAndSettle();
    expect((p.dateFrom, p.dateTo), (today, today));
    expect(find.textContaining('Tarih: '), findsOneWidget);
    await t.tap(find.byTooltip('Tarih filtresini kaldır'));
    await t.pumpAndSettle();
    expect(p.dateFrom, isNull);
  });

  testWidgets('DF-T4 küçük ekran ×2 taşma yok', (t) async {
    final p = await pump(t, scale: 2, size: const Size(360, 640));
    p.setFilters(from: ago(10), to: today);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.tap(find.byIcon(Icons.tune));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
