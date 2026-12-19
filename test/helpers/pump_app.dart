import 'package:flutter/material.dart';
import 'package:mobil_ders_projesi/core/app_theme.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/providers/auth_provider.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:provider/provider.dart';

import 'fake_auth_provider.dart';
import 'fake_item_repository.dart';
import 'fake_reference_repository.dart';

AppUser testUser({
  UserRole role = UserRole.user,
  String name = 'Ayşe Yılmaz',
  bool blocked = false,
}) =>
    AppUser(
      uid: 'u1',
      email: 'ayse@example.com',
      displayName: name,
      role: role,
      isBlocked: blocked,
    );

/// [home]'u sahte provider ile sarar. `textScale` büyük yazı testleri içindir.
Widget wrap(Widget home, FakeAuthProvider auth, {double textScale = 1}) {
  return ChangeNotifierProvider<AuthProvider>.value(
    value: auth,
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );
}

/// Hem oturum hem referans veri sağlayıcısıyla sarar.
Widget wrapRef(Widget home, FakeAuthProvider auth, ReferenceProvider ref,
    {double textScale = 1}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<ReferenceProvider>.value(value: ref),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );
}

/// Üç sağlayıcıyla da sarar (oturum, referans veri, ilan). Verilmeyenler boş sahtelerdir;
/// akışlar `start()` çağrılmadıkça açılmaz.
Widget wrapAll(Widget home, FakeAuthProvider auth,
    {ReferenceProvider? ref, ItemsProvider? items, double textScale = 1}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<ReferenceProvider>.value(
          value: ref ?? ReferenceProvider(FakeReferenceRepository())),
      ChangeNotifierProvider<ItemsProvider>.value(
          value: items ?? ItemsProvider(FakeItemRepository())),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );
}

/// Test için hazır ilan.
Item testItem({
  String id = 'i1',
  ItemType type = ItemType.lost,
  ItemStatus status = ItemStatus.active,
  String title = 'Siyah cüzdan',
  String description = 'İçinde kartlar var, siyah deri cüzdan.',
  String categoryId = 'cuzdan',
  String categoryName = 'Cüzdan',
  String districtId = 'kale',
  String districtName = 'Kale',
  String? neighborhoodId,
  DateTime? eventDate,
  String? note,
  String createdBy = 'u1',
  DateTime? expiresAt,
  DateTime? createdAt,
  String? rejectionReason,
}) =>
    Item(
      id: id,
      type: type,
      status: status,
      title: title,
      description: description,
      categoryId: categoryId,
      categoryName: categoryName,
      districtId: districtId,
      districtName: districtName,
      neighborhoodId: neighborhoodId,
      eventDate: eventDate ?? DateTime(2026, 12, 10),
      currentLocationNote: note,
      createdBy: createdBy,
      expiresAt: expiresAt ?? DateTime.now().add(const Duration(days: 30)),
      createdAt: createdAt ?? DateTime(2026, 12, 11),
      rejectionReason: rejectionReason,
    );
