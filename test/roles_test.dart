import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/role_access.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/audit_log.dart';
import 'package:mobil_ders_projesi/providers/role_permissions_provider.dart';
import 'package:mobil_ders_projesi/repositories/role_permissions_repository.dart';
import 'package:mobil_ders_projesi/screens/admin/roles_screen.dart';
import 'package:mobil_ders_projesi/screens/shell/app_shell.dart';
import 'package:provider/provider.dart';

import 'admin_users_test.dart' show admin;
import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

class FakeRoles implements RolePermissionsRepository {
  FakeRoles([this.screens = const {}]);

  final Map<UserRole, Set<String>> screens;
  final saved = <(UserRole, Set<String>)>[];

  @override
  Stream<Map<UserRole, Set<String>>> watch() => Stream.value(screens);

  @override
  Future<void> save(
    AppUser actor,
    UserRole role,
    Set<String> before,
    Set<String> after,
  ) async => saved.add((role, after));
}

Future<void> pump(
  WidgetTester t,
  Widget home,
  FakeRoles r, {
  AppUser? as,
  double scale = 1,
  Size size = const Size(800, 2400),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => RolePermissionsProvider(r)..start(),
      child: wrap(
        home,
        FakeAuthProvider()..profile = as ?? admin,
        textScale: scale,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('A-T18 menü kapatılır, zorunlu menüde anahtar yok', (t) async {
    final r = FakeRoles();
    await pump(t, const RolesScreen(), r);
    expect(find.byKey(const ValueKey('user-items')), findsNothing);
    await t.tap(find.byKey(const ValueKey('user-create')));
    await t.pumpAndSettle();
    expect(r.saved.single.$1, UserRole.user);
    expect(r.saved.single.$2, {'home', 'items', 'notifications', 'profile'});
  });

  testWidgets('A-T19 kabuk kapatılan menüyü göstermez', (t) async {
    await pump(
      t,
      AppShell(pageBuilder: (tab, _) => Text(tab.name)),
      FakeRoles({
        UserRole.user: {'home', 'items', 'profile'},
      }),
      as: testUser(),
    );
    expect(find.text('Bildirimler'), findsNothing);
    expect(find.text('İlan Ver'), findsNothing);
    expect(find.text('İlanlar'), findsWidgets);
  });

  test('A-T20 zorunlu menü gizlenemez ve günlük özeti', () async {
    final p = RolePermissionsProvider(FakeRoles({UserRole.admin: {}}))..start();
    await Future<void>.delayed(Duration.zero);
    expect(p.isVisible(UserRole.admin, AppTab.admin), isTrue);
    expect(p.isVisible(UserRole.admin, AppTab.notifications), isFalse);
    expect(
      await p.setVisible(admin, UserRole.user, AppTab.items, false),
      'Bu menü kapatılamaz.',
    );
    p.dispose();
    const log = AuditLog(
      id: '1',
      actorId: 'a',
      action: 'role.update',
      targetId: 'user',
      before: {
        'screens': ['home', 'create'],
      },
      after: {
        'screens': ['home'],
      },
    );
    expect(
      log.change,
      'Kullanıcı\nÖnce: Ana Sayfa, İlan Ver\nSonra: Ana Sayfa',
    );
  });

  testWidgets('A-T21 yetki ve küçük ekran ×2', (t) async {
    await pump(
      t,
      const RolesScreen(),
      FakeRoles(),
      as: testUser(role: UserRole.moderator),
    );
    expect(find.text('Bu sayfaya erişim izniniz yok.'), findsOneWidget);
    await pump(
      t,
      const RolesScreen(),
      FakeRoles(),
      scale: 2,
      size: const Size(320, 568),
    );
    expect(t.takeException(), isNull);
  });
}
