import 'package:flutter/material.dart';

import '../models/app_user.dart';

/// Alt gezinme çubuğundaki sekme kimlikleri.
enum AppTab { home, items, create, notifications, profile, moderation, admin }

/// Yöneticinin rol bazında kapatabildiği menüler; diğerleri hep açıktır.
const optionalTabs = {AppTab.create, AppTab.notifications, AppTab.moderation};

/// Bir sekmenin görünümü (etiket + ikonlar).
class AppDestination {
  const AppDestination(this.id, this.label, this.icon, this.selectedIcon);

  final AppTab id;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Rol → sekme eşlemesinin kaynağı. İleride Firestore `role_permissions`
/// ile değiştirilebilir (docs/03 ADR A-9). Bu yalnızca görünürlüktür;
/// gerçek yetki `firestore.rules` içindedir.
abstract class RoleAccessSource {
  List<AppDestination> tabsFor(UserRole role);
}

/// Kodda sabit tutulan varsayılan eşleme (docs/modules/navigation-dashboard.md §4).
class StaticRoleAccess implements RoleAccessSource {
  const StaticRoleAccess();

  static const _all = <AppTab, AppDestination>{
    AppTab.home: AppDestination(
      AppTab.home,
      'Ana Sayfa',
      Icons.home_outlined,
      Icons.home,
    ),
    AppTab.items: AppDestination(
      AppTab.items,
      'İlanlar',
      Icons.search,
      Icons.search,
    ),
    AppTab.create: AppDestination(
      AppTab.create,
      'İlan Ver',
      Icons.add_circle_outline,
      Icons.add_circle,
    ),
    AppTab.notifications: AppDestination(
      AppTab.notifications,
      'Bildirimler',
      Icons.notifications_outlined,
      Icons.notifications,
    ),
    AppTab.profile: AppDestination(
      AppTab.profile,
      'Profil',
      Icons.person_outline,
      Icons.person,
    ),
    AppTab.moderation: AppDestination(
      AppTab.moderation,
      'Moderasyon',
      Icons.fact_check_outlined,
      Icons.fact_check,
    ),
    AppTab.admin: AppDestination(
      AppTab.admin,
      'Yönetim',
      Icons.admin_panel_settings_outlined,
      Icons.admin_panel_settings,
    ),
  };

  static const _byRole = <UserRole, List<AppTab>>{
    UserRole.user: [
      AppTab.home,
      AppTab.items,
      AppTab.create,
      AppTab.notifications,
      AppTab.profile,
    ],
    UserRole.viewer: [AppTab.home, AppTab.items, AppTab.profile],
    UserRole.moderator: [
      AppTab.home,
      AppTab.items,
      AppTab.moderation,
      AppTab.notifications,
      AppTab.profile,
    ],
    UserRole.admin: [
      AppTab.home,
      AppTab.items,
      AppTab.admin,
      AppTab.notifications,
      AppTab.profile,
    ],
  };

  @override
  List<AppDestination> tabsFor(UserRole role) => [
    for (final id in _byRole[role]!) _all[id]!,
  ];
}
