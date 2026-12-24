import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/providers/admin_users_provider.dart';
import 'package:mobil_ders_projesi/repositories/admin_user_repository.dart';
import 'package:mobil_ders_projesi/screens/admin/users_screen.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

class FakeAdminUsers implements AdminUserRepository {
  FakeAdminUsers(this.users);

  final List<AppUser> users;
  final calls = <String>[];
  bool fail = false;

  @override
  Stream<List<AppUser>> watchUsers() => Stream.value(users);

  @override
  Future<void> setRole(AppUser actor, AppUser target, UserRole role) async {
    if (fail) throw Exception('x');
    calls.add('role ${target.uid} ${role.name}');
  }

  @override
  Future<void> setBlocked(AppUser actor, AppUser target, bool blocked) async {
    if (fail) throw Exception('x');
    calls.add('block ${target.uid} $blocked');
  }
}

final admin = testUser(role: UserRole.admin, uid: 'a', name: 'Admin Kişi');

FakeAdminUsers repo() => FakeAdminUsers([
  admin,
  testUser(uid: 'b', name: 'İnci Ak'),
  testUser(uid: 'c', name: 'Can Er', role: UserRole.moderator, blocked: true),
]);

Future<void> pump(
  WidgetTester t,
  FakeAdminUsers r, {
  AppUser? as,
  double scale = 1,
  Size size = const Size(800, 2400),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    Provider<AdminUserRepository>.value(
      value: r,
      child: wrap(
        const UsersScreen(),
        FakeAuthProvider()..profile = as ?? admin,
        textScale: scale,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('A-T1 arama (Türkçe harf) ve süzgeç', () async {
    final p = AdminUsersProvider(repo());
    await Future<void>.delayed(Duration.zero);
    p.search('inci');
    expect(p.visible.map((u) => u.uid), ['b']);
    p.search('');
    p.filter(blockedOnly: true);
    expect(p.visible.map((u) => u.uid), ['c']);
    p.filter(role: UserRole.admin);
    expect(p.visible.map((u) => u.uid), ['a']);
    p.dispose();
  });

  testWidgets('A-T2 rol onayla değişir, vazgeçilince değişmez', (t) async {
    final r = repo();
    await pump(t, r);
    for (final answer in ['Vazgeç', 'Değiştir']) {
      await t.tap(find.text('Rolü değiştir').last); // İnci Ak
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(ListTile, 'Görüntüleyici'));
      await t.pumpAndSettle();
      await t.tap(find.text(answer));
      await t.pumpAndSettle();
    }
    expect(r.calls, ['role b viewer']);
    expect(find.text('Rol güncellendi.'), findsOneWidget);
  });

  testWidgets('A-T3 engelle ve engeli kaldır', (t) async {
    final r = repo();
    await pump(t, r);
    await t.tap(find.text('Engelle'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Engelle'));
    await t.pumpAndSettle();
    await t.tap(find.text('Engeli kaldır'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Kaldır'));
    await t.pumpAndSettle();
    expect(r.calls, ['block b true', 'block c false']);
  });

  testWidgets('A-T4 kendi hesabında eylem yok', (t) async {
    await pump(t, repo());
    expect(find.text('Bu senin hesabın.'), findsOneWidget);
    expect(find.text('Rolü değiştir'), findsNWidgets(2));
  });

  testWidgets('A-T5 yönetici olmayan göremez', (t) async {
    await pump(t, repo(), as: testUser(role: UserRole.moderator));
    expect(find.text('Bu sayfaya erişim izniniz yok.'), findsOneWidget);
  });

  testWidgets('A-T6 hata iletisi', (t) async {
    final r = repo()..fail = true;
    await pump(t, r);
    await t.tap(find.text('Engelle'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Engelle'));
    await t.pumpAndSettle();
    expect(find.text('İşlem tamamlanamadı. Tekrar deneyin.'), findsOneWidget);
  });

  testWidgets('A-T7 küçük ekran ×2 taşma yok', (t) async {
    await pump(t, repo(), scale: 2, size: const Size(320, 568));
    expect(t.takeException(), isNull);
  });
}
