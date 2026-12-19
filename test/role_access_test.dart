import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/role_access.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';

List<AppTab> ids(UserRole r) =>
    const StaticRoleAccess().tabsFor(r).map((d) => d.id).toList();

void main() {
  group('RoleAccess', () {
    test('RA-1 user sekmeleri', () {
      expect(ids(UserRole.user), [
        AppTab.home,
        AppTab.items,
        AppTab.create,
        AppTab.notifications,
        AppTab.profile,
      ]);
    });
    test('RA-2 viewer sekmeleri', () {
      expect(ids(UserRole.viewer), [AppTab.home, AppTab.items, AppTab.profile]);
    });
    test('RA-3 moderator sekmeleri', () {
      expect(ids(UserRole.moderator), [
        AppTab.home,
        AppTab.items,
        AppTab.moderation,
        AppTab.notifications,
        AppTab.profile,
      ]);
    });
    test('RA-4 admin sekmeleri', () {
      expect(ids(UserRole.admin), [
        AppTab.home,
        AppTab.items,
        AppTab.admin,
        AppTab.notifications,
        AppTab.profile,
      ]);
    });
    test('RA-5 yalnız user "İlan Ver" görür; yalnız moderatör/yönetici panel', () {
      for (final r in UserRole.values) {
        expect(ids(r).contains(AppTab.create), r == UserRole.user, reason: '$r');
        expect(ids(r).contains(AppTab.moderation), r == UserRole.moderator);
        expect(ids(r).contains(AppTab.admin), r == UserRole.admin);
      }
    });
    test('RA-6 viewer salt okunur: yazma/panel sekmeleri yok', () {
      final v = ids(UserRole.viewer);
      for (final t in [
        AppTab.create,
        AppTab.notifications,
        AppTab.moderation,
        AppTab.admin
      ]) {
        expect(v.contains(t), isFalse);
      }
    });
  });

  group('AppUser.isBlocked', () {
    test('M-1 alan yoksa false', () {
      expect(AppUser.fromMap('u', {'role': 'user'}).isBlocked, isFalse);
    });
    test('M-2 true ise true', () {
      expect(AppUser.fromMap('u', {'isBlocked': true}).isBlocked, isTrue);
    });
    test('M-3 yanlış tip (string) false sayılır', () {
      expect(AppUser.fromMap('u', {'isBlocked': 'true'}).isBlocked, isFalse);
    });
  });
}
