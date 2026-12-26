import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/audit_log.dart';
import 'package:mobil_ders_projesi/providers/audit_log_provider.dart';
import 'package:mobil_ders_projesi/repositories/admin_user_repository.dart';
import 'package:mobil_ders_projesi/repositories/audit_log_repository.dart';
import 'package:mobil_ders_projesi/screens/admin/audit_log_screen.dart';
import 'package:provider/provider.dart';

import 'admin_users_test.dart' show admin, repo;
import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

/// Moderatör ve tanım işlemlerinin günlüğü — docs/modules/admin.md §7.
class _Logs implements AuditLogRepository {
  @override
  Stream<List<AuditLog>> watchRecent({int limit = 200}) => Stream.value(const [
    AuditLog(
      id: '1',
      actorId: 'a',
      action: 'item.reject',
      targetId: 'i1',
      after: {'title': 'Siyah cüzdan', 'note': 'Açıklama yetersiz'},
    ),
    AuditLog(
      id: '2',
      actorId: 'a',
      action: 'drop_off_point.update',
      targetId: 'p1',
      after: {'title': 'Zabıta Bürosu', 'isActive': false},
    ),
  ]);
}

Future<void> _pump(
  WidgetTester t, {
  double scale = 1,
  Size size = const Size(800, 2400),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuditLogRepository>.value(value: _Logs()),
        Provider<AdminUserRepository>.value(value: repo()),
      ],
      child: wrap(
        const AuditLogScreen(),
        FakeAuthProvider()..profile = admin,
        textScale: scale,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('A-T22 etiket, başlık, gerekçe ve değişiklik özeti', () async {
    final logs = await _Logs().watchRecent().first;
    expect(logs[0].label, 'İlan reddi');
    expect(logs[0].title, 'Siyah cüzdan');
    expect(logs[0].note, 'Açıklama yetersiz');
    expect(logs[1].label, 'Teslim noktası güncelleme');
    expect(logs[1].change, 'Durum: pasif');
  });

  testWidgets('A-T23 kartta kayıt ve gerekçe; başlıkla arama', (t) async {
    await _pump(t);
    expect(find.text('Kayıt: Siyah cüzdan'), findsOneWidget);
    expect(find.text('Gerekçe: Açıklama yetersiz'), findsOneWidget);
    final p = t
        .element(find.text('Kayıt: Siyah cüzdan'))
        .read<AuditLogProvider>();
    p.search('zabıta');
    await t.pumpAndSettle();
    expect(find.text('Kayıt: Siyah cüzdan'), findsNothing);
    expect(find.text('Kayıt: Zabıta Bürosu'), findsOneWidget);
  });

  testWidgets('A-T24 küçük ekran ×2 taşma yok', (t) async {
    await _pump(t, scale: 2, size: const Size(320, 568));
    expect(t.takeException(), isNull);
  });

  test('A-T25 her işlem türü kuralda tanımlı', () {
    final rules = File('firestore.rules').readAsStringSync();
    for (final action in AuditLog.actions.keys) {
      expect(rules.contains("'$action'"), isTrue, reason: action);
    }
  });
}
