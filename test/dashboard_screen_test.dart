import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/role_access.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/screens/home/dashboard_screen.dart';
import 'package:mobil_ders_projesi/screens/items/items_screen.dart';
import 'package:mobil_ders_projesi/screens/shell/app_shell.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

void main() {
  Future<AppTab?> pumpDash(WidgetTester t, UserRole r,
      {String name = 'Ayşe Yılmaz', double scale = 1}) async {
    final a = FakeAuthProvider()..profile = testUser(role: r, name: name);
    await t.pumpWidget(
        wrap(DashboardScreen(onOpenTab: (_) {}), a, textScale: scale));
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
    UserRole.user: ['Kayıp ilanı ver', 'Bulunan eşya ilanı ver', 'Taleplerim'],
    UserRole.viewer: ['İlanlara göz at'],
    UserRole.moderator: ['Onay bekleyen ilanlar', 'Talepler', 'Şikayetler'],
    UserRole.admin: ['Kullanıcılar', 'Tanımlar', 'Raporlar'],
  };

  for (final r in UserRole.values) {
    testWidgets('D-3..6 ${r.name}: yalnız kendi kartları görünür', (t) async {
      await pumpDash(t, r);
      for (final e in cards.entries) {
        for (final title in e.value) {
          expect(find.text(title), e.key == r ? findsOneWidget : findsNothing,
              reason: '${e.key.name}/$title ($r bakıyor)');
        }
      }
    });
  }

  testWidgets('D-7 "İlanlara göz at" İlanlar sekmesine geçirir', (t) async {
    final a = FakeAuthProvider()..profile = testUser(role: UserRole.viewer);
    await t.pumpWidget(wrapAll(const AppShell(), a));
    await t.pumpAndSettle();
    await t.tap(find.text('İlanlara göz at'));
    await t.pumpAndSettle();
    expect(t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 1);
    expect(find.byType(ItemsScreen), findsOneWidget);
  });

  testWidgets('D-7b sekmesiz kart "yakında" bildirimi gösterir', (t) async {
    await pumpDash(t, UserRole.user);
    await t.tap(find.text('Taleplerim'));
    await t.pump();
    expect(find.text('Bu bölüm yakında eklenecek.'), findsOneWidget);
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
