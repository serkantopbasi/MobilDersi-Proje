import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/role_access.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/repositories/stats_repository.dart';
import 'package:mobil_ders_projesi/screens/admin/statistics_screen.dart';
import 'package:mobil_ders_projesi/screens/claims/claims_screen.dart';
import 'package:mobil_ders_projesi/screens/claims/match_suggestions_screen.dart';
import 'package:mobil_ders_projesi/screens/home/dashboard_screen.dart';
import 'package:mobil_ders_projesi/screens/items/items_screen.dart';
import 'package:mobil_ders_projesi/screens/shell/app_shell.dart';

import 'package:provider/provider.dart';

import 'package:mobil_ders_projesi/widgets/floating_nav_bar.dart';
import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';
import 'statistics_test.dart' show FakeStats;

void main() {
  Future<AppTab?> pumpDash(
    WidgetTester t,
    UserRole r, {
    String name = 'Ayşe Yılmaz',
    double scale = 1,
  }) async {
    final a = FakeAuthProvider()..profile = testUser(role: r, name: name);
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      wrapAll(DashboardScreen(onOpenTab: (_) {}), a, textScale: scale),
    );
    return null;
  }

  testWidgets('D-1 karşılama ilk adı kullanır', (t) async {
    await pumpDash(t, UserRole.user, name: 'Ayşe Nur Yılmaz');
    expect(find.text('Merhaba, Ayşe'), findsOneWidget);
  });

  testWidgets('D-2 rol çipi', (t) async {
    await pumpDash(t, UserRole.moderator);
    expect(find.text('Moderatör'), findsOneWidget);
  });

  const cards = {
    UserRole.user: [
      'Kayıp ilanı ver',
      'Bulunan eşya ilanı ver',
      'Taleplerim',
      'Eşleşme önerilerim',
    ],
    UserRole.viewer: ['İlanlara göz at'],
    UserRole.moderator: [
      'Onay bekleyen ilanlar',
      'Talepler',
      'Şikayetler',
      'Taleplerim',
      'Eşleşme önerilerim',
    ],
    UserRole.admin: [
      'Kullanıcılar',
      'Tanımlar',
      'Raporlar',
      'Taleplerim',
      'Eşleşme önerilerim',
    ],
  };

  for (final r in UserRole.values) {
    testWidgets('D-3..6 ${r.name}: yalnız kendi kartları görünür', (t) async {
      await pumpDash(t, r);
      for (final e in cards.entries) {
        for (final title in e.value) {
          // Ortak kartlar (ör. "Taleplerim") birden çok rolde bulunur.
          final shown = cards[r]!.contains(title);
          expect(
            find.text(title, skipOffstage: false),
            shown ? findsOneWidget : findsNothing,
            reason: '${e.key.name}/$title ($r bakıyor)',
          );
        }
      }
    });
  }

  testWidgets('D-7 "İlanlara göz at" İlanlar sekmesine geçirir', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final a = FakeAuthProvider()..profile = testUser(role: UserRole.viewer);
    await t.pumpWidget(wrapAll(const AppShell(), a));
    await t.pumpAndSettle();
    await t.tap(find.text('İlanlara göz at'));
    await t.pumpAndSettle();
    expect(
      t.widget<FloatingNavBar>(find.byType(FloatingNavBar)).selectedIndex,
      1,
    );
    expect(find.byType(ItemsScreen), findsOneWidget);
  });

  testWidgets(
    'D-7b "Taleplerim" ve "Eşleşme önerilerim" kartları ekranlarını açar',
    (t) async {
      await pumpDash(t, UserRole.user);
      await t.tap(find.text('Taleplerim'));
      await t.pumpAndSettle();
      expect(find.byType(ClaimsScreen), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.text('Eşleşme önerilerim'));
      await t.pumpAndSettle();
      expect(find.byType(MatchSuggestionsScreen), findsOneWidget);
    },
  );

  testWidgets('RS-9b "Raporlar" kartı raporlar ekranını açar', (t) async {
    await t.pumpWidget(
      Provider<StatsRepository>.value(
        value: FakeStats(),
        child: wrapAll(
          DashboardScreen(onOpenTab: (_) {}),
          FakeAuthProvider()..profile = testUser(role: UserRole.admin),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Raporlar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Raporlar'));
    await t.pumpAndSettle();
    expect(find.byType(StatisticsScreen), findsOneWidget);
  });

  testWidgets('D-8 yazı %200: taşma hatası yok', (t) async {
    await pumpDash(t, UserRole.admin, scale: 2);
    expect(t.takeException(), isNull);
  });

  testWidgets('D-9 profil yoksa "Profil bulunamadı"', (t) async {
    final a = FakeAuthProvider();
    await t.pumpWidget(wrap(DashboardScreen(onOpenTab: (_) {}), a));
    expect(find.text('Profil bulunamadı.'), findsOneWidget);
  });
}
