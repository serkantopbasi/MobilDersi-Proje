import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/audit_log.dart';
import 'package:mobil_ders_projesi/providers/audit_log_provider.dart';
import 'package:mobil_ders_projesi/repositories/admin_user_repository.dart';
import 'package:mobil_ders_projesi/repositories/audit_log_repository.dart';
import 'package:mobil_ders_projesi/screens/admin/audit_log_screen.dart';
import 'package:provider/provider.dart';

import 'admin_users_test.dart' show admin, repo;
import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

class FakeLogs implements AuditLogRepository {
  @override
  Stream<List<AuditLog>> watchRecent({int limit = 200}) => Stream.value([
    AuditLog(
      id: '1',
      actorId: 'a',
      action: 'user.role_change',
      targetId: 'b',
      before: const {'role': 'user'},
      after: const {'role': 'moderator'},
      createdAt: DateTime(2026, 12, 24, 9, 5),
    ),
    AuditLog(
      id: '2',
      actorId: 'a',
      action: 'user.block',
      targetId: 'c',
      createdAt: DateTime(2026, 12, 20),
    ),
    AuditLog(
      id: '3',
      actorId: 'a',
      action: 'user.unblock',
      targetId: 'yok',
      createdAt: DateTime(2026, 11, 1),
    ),
  ]);
}

Future<void> pump(
  WidgetTester t, {
  AppUser? as,
  double scale = 1,
  Size size = const Size(800, 2400),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuditLogRepository>.value(value: FakeLogs()),
        Provider<AdminUserRepository>.value(value: repo()),
      ],
      child: wrap(
        const AuditLogScreen(),
        FakeAuthProvider()..profile = as ?? admin,
        textScale: scale,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('A-T8 işlem, tarih ve ad süzgeçleri', () async {
    final p = AuditLogProvider(
      FakeLogs(),
      repo(),
      now: () => DateTime(2026, 12, 24, 12),
    );
    await Future<void>.delayed(Duration.zero);
    List<String> ids() => [for (final l in p.visible) l.id];
    expect(ids(), ['1', '2', '3']);
    p.setPeriod(LogPeriod.today);
    expect(ids(), ['1']);
    p.setPeriod(LogPeriod.week);
    expect(ids(), ['1', '2']);
    p.setAction('user.block');
    expect(ids(), ['2']);
    p.setAction(null);
    p.setPeriod(LogPeriod.all);
    p.search('inci');
    expect(ids(), ['1']);
    p.dispose();
  });

  testWidgets('A-T9 kart içeriği', (t) async {
    await pump(t);
    expect(find.text('24.12.2026 09:05'), findsOneWidget);
    expect(find.text('Hesap: İnci Ak'), findsOneWidget);
    expect(find.text('Kullanıcı → Moderatör'), findsOneWidget);
    expect(find.text('Yapan: Admin Kişi'), findsNWidgets(3));
    expect(find.text('Hesap: Bilinmeyen kullanıcı'), findsOneWidget);
  });

  testWidgets('A-T10 kullanıcı göremez, moderatör görür', (t) async {
    await pump(t, as: testUser(role: UserRole.user));
    expect(find.text('Bu sayfaya erişim izniniz yok.'), findsOneWidget);
    await pump(t, as: testUser(role: UserRole.moderator));
    expect(find.text('Bu sayfaya erişim izniniz yok.'), findsNothing);
  });

  testWidgets('A-T11 küçük ekran ×2 taşma yok', (t) async {
    await pump(t, scale: 2, size: const Size(320, 568));
    expect(t.takeException(), isNull);
  });
}
