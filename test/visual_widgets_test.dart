import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/app_theme.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/screens/profile/profile_stub_screen.dart';
import 'package:mobil_ders_projesi/widgets/action_tile.dart';
import 'package:mobil_ders_projesi/widgets/empty_state.dart';
import 'package:mobil_ders_projesi/widgets/item_card.dart';
import 'package:mobil_ders_projesi/widgets/section_header.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

Widget _host(Widget child, {double scale = 1, ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.light(),
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: c!,
  ),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  testWidgets('V-1 ActionTile: başlık, dokunma ve düğme anlamı', (t) async {
    var taps = 0;
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      _host(
        ActionTile(
          icon: Icons.tune,
          title: 'Tanımlar',
          subtitle: 'Alt',
          onTap: () => taps++,
        ),
      ),
    );
    expect(find.text('Tanımlar'), findsOneWidget);
    expect(find.text('Alt'), findsOneWidget);
    await t.tap(find.text('Tanımlar'));
    expect(taps, 1);
    expect(t.getSemantics(find.byType(ActionTile)), isNotNull);
    handle.dispose();
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('V-2 ActionGrid tek sayıda kart, ölçek $scale: taşma yok', (
      t,
    ) async {
      t.view.physicalSize = const Size(400, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        _host(
          ActionGrid(
            children: [
              for (final n in ['Bir', 'İki', 'Üç uzun bir kart başlığı burada'])
                ActionCard(icon: Icons.star, title: n, onTap: () {}),
            ],
          ),
          scale: scale,
        ),
      );
      expect(t.takeException(), isNull);
      expect(find.byType(ActionCard), findsNWidgets(3));
    });
  }

  testWidgets('V-2b ActionGrid: aynı satırdaki kartlar eşit yükseklikte', (
    t,
  ) async {
    await t.pumpWidget(
      _host(
        ActionGrid(
          children: [
            ActionCard(icon: Icons.star, title: 'Kısa', onTap: () {}),
            ActionCard(
              icon: Icons.star,
              title: 'Bu başlık iki satıra taşacak kadar uzun',
              onTap: () {},
            ),
          ],
        ),
      ),
    );
    final a = t.getSize(find.byType(ActionCard).first).height;
    final b = t.getSize(find.byType(ActionCard).last).height;
    expect(a, b);
  });

  testWidgets('V-3 SectionHeader: başlık ve header anlamı', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(_host(const SectionHeader('Hızlı erişim')));
    expect(find.text('Hızlı erişim'), findsOneWidget);
    expect(
      t.getSemantics(find.text('Hızlı erişim')).flagsCollection.isHeader,
      isTrue,
    );
    handle.dispose();
  });

  testWidgets('V-4 ItemCard: tür etiketi ve durum rozeti', (t) async {
    await t.pumpWidget(
      _host(
        Column(
          children: [
            ItemCard(
              item: testItem(title: 'A'),
              onTap: () {},
            ),
            ItemCard(
              item: testItem(
                type: ItemType.found,
                title: 'B',
                status: ItemStatus.pending,
              ),
              showStatus: true,
              onTap: () {},
            ),
          ],
        ),
      ),
    );
    expect(find.text('Kayıp'), findsOneWidget);
    expect(find.text('Bulunan'), findsOneWidget);
    expect(find.text(ItemStatus.pending.label), findsOneWidget);
  });

  test('V-5 AppTheme: şema, köşe yarıçapları ve turuncu vurgu', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      expect(theme.useMaterial3, isTrue);
      final card = theme.cardTheme.shape! as RoundedRectangleBorder;
      expect(card.borderRadius, BorderRadius.circular(AppSpacing.radiusCard));
      final filled =
          theme.filledButtonTheme.style!.shape!.resolve({})!
              as RoundedRectangleBorder;
      expect(
        filled.borderRadius,
        BorderRadius.circular(AppSpacing.radiusInput),
      );
      final hsl = HSLColor.fromColor(theme.colorScheme.tertiary);
      expect(hsl.hue, inInclusiveRange(15, 40), reason: 'turuncu aile');
    }
    expect(AppTheme.dark().colorScheme.brightness, Brightness.dark);
  });

  testWidgets('V-6 EmptyState: eylem düğmesi çalışır', (t) async {
    var n = 0;
    await t.pumpWidget(
      _host(
        SizedBox(
          height: 500,
          child: EmptyState(
            icon: Icons.search_off,
            title: 'Boş',
            message: 'Açıklama',
            actionLabel: 'Temizle',
            onAction: () => n++,
          ),
        ),
      ),
    );
    await t.tap(find.text('Temizle'));
    expect(n, 1);
  });

  testWidgets('V-7 Profil: avatar baş harfi, çıkış signOut çağırır', (t) async {
    final a = FakeAuthProvider()..profile = testUser(name: 'ayşe yılmaz');
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(wrap(const ProfileStubScreen(), a));
    expect(find.text('A'), findsOneWidget);
    expect(find.text('Rol: ${UserRole.user.label}'), findsOneWidget);
    await t.tap(find.text('Çıkış yap'));
    expect(a.signOutCalls, 1);
  });

  testWidgets('V-8 koyu temada ana bileşenler hatasız çizilir', (t) async {
    await t.pumpWidget(
      _host(
        Column(
          children: [
            ActionTile(icon: Icons.tune, title: 'X', onTap: () {}),
            ItemCard(item: testItem(), onTap: () {}),
          ],
        ),
        theme: AppTheme.dark(),
      ),
    );
    expect(t.takeException(), isNull);
  });
}
