import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/role_access.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/coming_soon_screen.dart';
import '../admin/admin_hub_screen.dart';
import '../home/dashboard_screen.dart';
import '../items/item_form_screen.dart';
import '../items/items_screen.dart';
import '../moderation/moderation_screen.dart';
import '../profile/profile_stub_screen.dart';

/// Giriş sonrası kabuk: role göre alt gezinme çubuğu + sekme sayfaları.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.access = const StaticRoleAccess(),
    this.pageBuilder,
  });

  final RoleAccessSource access;

  /// Testlerde sayfaları değiştirmek için; null ise varsayılan sayfalar.
  final Widget Function(AppTab tab, void Function(AppTab) openTab)?
      pageBuilder;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppTab _selected = AppTab.home;

  Widget _defaultPage(AppTab tab, void Function(AppTab) openTab) =>
      switch (tab) {
        AppTab.home => DashboardScreen(onOpenTab: openTab),
        AppTab.profile => const ProfileStubScreen(),
        AppTab.items => const ItemsScreen(),
        AppTab.create => const ItemFormScreen(),
        AppTab.notifications => const ComingSoonScreen(
            title: 'Bildirimler', description: 'Bildirimler yakında'),
        AppTab.moderation => const ModerationScreen(),
        AppTab.admin => const AdminHubScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().profile?.role;
    if (role == null) return const SizedBox.shrink();
    final tabs = widget.access.tabsFor(role);
    // Seçili sekme yeni rolde yoksa ilk sekmeye dön.
    var index = tabs.indexWhere((t) => t.id == _selected);
    if (index < 0) index = 0;

    void openTab(AppTab tab) {
      if (tabs.any((t) => t.id == tab)) setState(() => _selected = tab);
    }

    final build = widget.pageBuilder ?? _defaultPage;
    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          for (final t in tabs)
            KeyedSubtree(key: ValueKey(t.id), child: build(t.id, openTab)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (i) => setState(() => _selected = tabs[i].id),
        destinations: [
          for (final t in tabs)
            NavigationDestination(
              icon: Icon(t.icon),
              selectedIcon: Icon(t.selectedIcon),
              label: t.label,
            ),
        ],
      ),
    );
  }
}
