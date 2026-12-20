import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/items/items_screen.dart';
import 'package:mobil_ders_projesi/widgets/item_card.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

/// İlanlar sayfası görünümü. Şartname: `docs/prompts/items-redesign.md`.
void main() {
  final refRepo = FakeReferenceRepository(
    categories: const [
      ItemCategory(
        id: 'cuzdan',
        name: 'Cüzdan',
        icon: 'wallet',
        order: 1,
        isActive: true,
      ),
      ItemCategory(
        id: 'telefon',
        name: 'Telefon',
        icon: 'phone',
        order: 2,
        isActive: true,
      ),
    ],
    districts: const [
      District(id: 'kale', name: 'Kale', isActive: true),
      District(id: 'yesil', name: 'Yeşilyurt', isActive: true),
    ],
  );
  final a = testItem(id: 'l1', title: 'Siyah cüzdan');
  final b = testItem(
    id: 'l2',
    title: 'Telefon kılıfı',
    categoryId: 'telefon',
    categoryName: 'Telefon',
    districtId: 'yesil',
    districtName: 'Yeşilyurt',
  );
  final f = testItem(id: 'f1', type: ItemType.found, title: 'Bulunan anahtar');

  Future<ItemsProvider> pump(
    WidgetTester t, {
    double scale = 1,
    Size size = const Size(800, 2400),
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = ItemsProvider(FakeItemRepository(active: [a, b, f]))
      ..start('u1', isStaff: false);
    final ref = ReferenceProvider(refRepo)..start();
    await t.pumpWidget(
      wrapAll(
        const ItemsScreen(),
        FakeAuthProvider()..profile = testUser(role: UserRole.user),
        ref: ref,
        items: items,
        textScale: scale,
      ),
    );
    await t.pumpAndSettle();
    return items;
  }

  ColorScheme scheme(WidgetTester t) =>
      Theme.of(t.element(find.byType(Scaffold).first)).colorScheme;

  Color indicatorColor(WidgetTester t) {
    final bar = t.widget<TabBar>(find.byType(TabBar));
    return (bar.indicator! as BoxDecoration).color!;
  }

  testWidgets('R-1 hap sekme çubuğu: metinler, ikonlar, sekme değişimi', (
    t,
  ) async {
    await pump(t);
    expect(find.text('Kayıp (2)'), findsOneWidget);
    expect(find.text('Bulunan (1)'), findsOneWidget);
    expect(find.byIcon(Icons.search_off), findsWidgets);
    await t.tap(find.text('Bulunan (1)'));
    await t.pumpAndSettle();
    expect(find.text('Bulunan anahtar'), findsOneWidget);
  });

  testWidgets(
    'R-2 gösterge rengi Kayıp turuncu, Bulunan teal; geçişte ara renk',
    (t) async {
      await pump(t);
      final s = scheme(t);
      Color dark(Color x) =>
          Color.alphaBlend(Colors.black.withValues(alpha: 0.22), x);
      expect(indicatorColor(t), dark(s.tertiary));
      await t.tap(find.text('Bulunan (1)'));
      await t.pump(); // animasyonu başlat
      await t.pump(const Duration(milliseconds: 150));
      final mid = indicatorColor(t);
      expect(mid, isNot(dark(s.tertiary)));
      expect(mid, isNot(dark(s.primary)));
      await t.pumpAndSettle();
      expect(indicatorColor(t), dark(s.primary));
    },
  );

  testWidgets(
    'R-3 filtre çipi: ✕ yalnız o filtreyi, Temizle hepsini kaldırır',
    (t) async {
      final items = await pump(t);
      items.setFilters(category: 'telefon', district: 'yesil');
      await t.pumpAndSettle();
      expect(find.text('Kategori: Telefon'), findsOneWidget);
      expect(find.text('İlçe: Yeşilyurt'), findsOneWidget);
      await t.tap(find.byTooltip('Kategori filtresini kaldır'));
      await t.pumpAndSettle();
      expect(find.text('Kategori: Telefon'), findsNothing);
      expect(items.categoryId, isNull);
      expect(items.districtId, 'yesil');
      await t.tap(find.text('Temizle'));
      await t.pumpAndSettle();
      expect(items.activeFilterCount, 0);
      expect(find.textContaining('İlçe:'), findsNothing);
    },
  );

  testWidgets('R-4 filtre yokken çip bölümü yok', (t) async {
    await pump(t);
    expect(find.byType(InputChip), findsNothing);
    expect(find.text('Temizle'), findsNothing);
  });

  group('ItemCard', () {
    Future<void> card(WidgetTester t, Item item, {DateTime? now}) =>
        t.pumpWidget(
          wrap(
            Scaffold(
              body: ItemCard(item: item, onTap: () {}, now: now),
            ),
            FakeAuthProvider(),
          ),
        );

    Color strip(WidgetTester t) => t
        .widget<Container>(
          find
              .descendant(
                of: find.byType(ItemCard),
                matching: find.byType(Container),
              )
              .first,
        )
        .color!;

    testWidgets('R-5a vurgu şeridi ve dolu etiket tür renginde', (t) async {
      await card(t, a);
      final s = Theme.of(t.element(find.byType(ItemCard))).colorScheme;
      expect(strip(t), s.tertiary);
      await card(t, f);
      expect(strip(t), s.primary);
      expect(find.text('Bulunan'), findsOneWidget);
    });

    testWidgets('R-5b "Yeni" yalnız son 48 saatte', (t) async {
      final created = DateTime(2026, 12, 20, 12);
      final item = testItem(createdAt: created);
      await card(t, item, now: created.add(const Duration(hours: 47)));
      expect(find.text('Yeni'), findsOneWidget);
      await card(t, item, now: created.add(const Duration(hours: 49)));
      expect(find.text('Yeni'), findsNothing);
    });
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(360, 640), 2.0),
  ]) {
    testWidgets('R-6 taşma yok $size ×$scale', (t) async {
      final items = await pump(t, scale: scale, size: size);
      expect(t.takeException(), isNull);
      items.setFilters(category: 'telefon', district: 'yesil');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
