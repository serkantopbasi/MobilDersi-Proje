import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/widgets/empty_state.dart';
import 'package:mobil_ders_projesi/widgets/role_guard.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

void main() {
  FakeAuthProvider as(UserRole r) =>
      FakeAuthProvider()..profile = testUser(role: r);

  testWidgets('G-1 izinli rol çocuğu görür', (t) async {
    await t.pumpWidget(wrap(
        const RoleGuard(allowed: {UserRole.admin}, child: Text('gizli')),
        as(UserRole.admin)));
    expect(find.text('gizli'), findsOneWidget);
  });

  testWidgets('G-2 izinsiz rol varsayılan fallback görür', (t) async {
    await t.pumpWidget(wrap(
        const RoleGuard(allowed: {UserRole.admin}, child: Text('gizli')),
        as(UserRole.user)));
    expect(find.text('gizli'), findsNothing);
    expect(find.text('Bu sayfaya erişim izniniz yok.'), findsOneWidget);
  });

  testWidgets('G-3 özel fallback kullanılır', (t) async {
    await t.pumpWidget(wrap(
        const RoleGuard(
            allowed: {UserRole.admin},
            fallback: Text('yok'),
            child: Text('gizli')),
        as(UserRole.viewer)));
    expect(find.text('yok'), findsOneWidget);
  });

  testWidgets('G-4 profil yoksa (rol bilinmiyor) erişim verilmez', (t) async {
    await t.pumpWidget(wrap(
        const RoleGuard(allowed: {UserRole.user}, child: Text('gizli')),
        FakeAuthProvider()));
    expect(find.text('gizli'), findsNothing);
  });

  testWidgets('E-1 EmptyState eylem butonu çalışır', (t) async {
    var n = 0;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: EmptyState(
                icon: Icons.info,
                title: 'Boş',
                actionLabel: 'Dene',
                onAction: () => n++))));
    await t.tap(find.text('Dene'));
    expect(n, 1);
  });
}
