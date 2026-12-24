import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_settings.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/audit_log.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/settings_provider.dart';
import 'package:mobil_ders_projesi/repositories/settings_repository.dart';
import 'package:mobil_ders_projesi/screens/admin/settings_screen.dart';
import 'package:provider/provider.dart';

import 'admin_users_test.dart' show admin;
import 'helpers/fake_item_repository.dart';
import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

class FakeSettings implements SettingsRepository {
  final saved = <AppSettings>[];

  @override
  Stream<AppSettings> watch() => Stream.value(const AppSettings());

  @override
  Future<void> save(
    AppUser actor,
    AppSettings before,
    AppSettings after,
  ) async => saved.add(after);
}

Future<void> pump(
  WidgetTester t,
  FakeSettings r, {
  AppUser? as,
  double scale = 1,
  Size size = const Size(800, 2400),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => SettingsProvider(r)..start(),
      child: wrap(
        const SettingsScreen(),
        FakeAuthProvider()..profile = as ?? admin,
        textScale: scale,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('A-T12 eksik ya da sınır dışı değer varsayılana döner', () {
    final s = AppSettings.fromMap({
      'itemValidityDays': 90,
      'maxPendingItemsPerUser': 999,
      'matchMinScore': 'x',
    });
    expect(s[SettingKey.itemValidityDays], 90);
    expect(s[SettingKey.maxPendingItems], 5);
    expect(s[SettingKey.matchMinScore], 60);
    expect(s[SettingKey.reportThreshold], 3);
  });

  testWidgets('A-T13 sınır dışı kaydedilmez, geçerli kaydedilir', (t) async {
    final r = FakeSettings();
    await pump(t, r);
    final field = find.byKey(const ValueKey('itemValidityDays'));
    await t.enterText(field, '3');
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(find.text('7 ile 360 arasında olmalı.'), findsOneWidget);
    expect(r.saved, isEmpty);
    await t.enterText(field, '90');
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(r.saved.single[SettingKey.itemValidityDays], 90);
    expect(find.text('Ayarlar kaydedildi.'), findsOneWidget);
  });

  testWidgets('A-T14 yönetici olmayan göremez', (t) async {
    await pump(t, FakeSettings(), as: testUser(role: UserRole.moderator));
    expect(find.text('Bu sayfaya erişim izniniz yok.'), findsOneWidget);
  });

  test('A-T15 günlükte ayar değişikliği özeti', () {
    const log = AuditLog(
      id: '1',
      actorId: 'a',
      action: 'settings.update',
      targetId: 'global',
      before: {'itemValidityDays': 60},
      after: {'itemValidityDays': 90},
    );
    expect(log.change, 'İlan geçerlilik süresi (gün): 60 → 90');
  });

  test('A-T17 ilan sağlayıcısı güncel sınırı kullanır', () {
    var settings = const AppSettings();
    final items = ItemsProvider(FakeItemRepository(), settings: () => settings);
    expect(items.maxPending, 5);
    settings = const AppSettings({SettingKey.maxPendingItems: 2});
    expect(items.maxPending, 2);
  });

  testWidgets('A-T16 küçük ekran ×2 taşma yok', (t) async {
    await pump(t, FakeSettings(), scale: 2, size: const Size(320, 568));
    expect(t.takeException(), isNull);
  });
}
