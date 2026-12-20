import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/role_access.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../core/app_theme.dart';
import '../../widgets/coming_soon_screen.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/floating_nav_bar.dart';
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
  final Widget Function(AppTab tab, void Function(AppTab) openTab)? pageBuilder;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppTab _selected = AppTab.home;

  /// Sekme başına seçilme sayacı: sekmeye her geçişte artar, giriş
  /// animasyonlarını yeniden oynatır (`TabReplay`).
  final Map<AppTab, int> _replay = {};

  void _select(AppTab tab) => setState(() {
    if (tab != _selected) _replay[tab] = (_replay[tab] ?? 0) + 1;
    _selected = tab;
  });

  Widget _defaultPage(AppTab tab, void Function(AppTab) openTab) =>
      switch (tab) {
        AppTab.home => DashboardScreen(onOpenTab: openTab),
        AppTab.profile => const ProfileStubScreen(),
        AppTab.items => const ItemsScreen(),
        AppTab.create => const ItemFormScreen(),
        AppTab.notifications => const ComingSoonScreen(
          title: 'Bildirimler',
          description: 'Bildirimler yakında',
        ),
        AppTab.moderation => const ModerationScreen(),
        AppTab.admin => const AdminHubScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    // Misafir `viewer` sekme kümesini görür (docs/prompts/guest-access.md §4.4).
    final role = auth.profile?.role ?? (auth.isGuest ? UserRole.viewer : null);
    if (role == null) return const SizedBox.shrink();
    final build = widget.pageBuilder ?? _defaultPage;
    // Misafir: alt çubuk ve Profil yok; yalnız Ana Sayfa. İlanlar ayrı sayfa
    // olarak açılır (docs/prompts/guest-access.md §4.5).
    if (auth.profile == null && auth.isGuest) {
      void openGuest(AppTab tab) {
        if (tab != AppTab.items) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => build(AppTab.items, (_) {})),
        );
      }

      return Scaffold(body: build(AppTab.home, openGuest));
    }
    final tabs = widget.access.tabsFor(role);
    // Seçili sekme yeni rolde yoksa ilk sekmeye dön.
    var index = tabs.indexWhere((t) => t.id == _selected);
    if (index < 0) index = 0;

    void openTab(AppTab tab) {
      if (tabs.any((t) => t.id == tab)) _select(tab);
    }

    return Scaffold(
      body: _FadeIndexedStack(
        index: index,
        children: [
          for (final t in tabs)
            KeyedSubtree(
              key: ValueKey(t.id),
              child: TabReplay(
                generation: _replay[t.id] ?? 0,
                child: build(t.id, openTab),
              ),
            ),
        ],
      ),
      bottomNavigationBar: FloatingNavBar(
        selectedIndex: index,
        onSelected: (i) => _select(tabs[i].id),
        tabs: tabs,
      ),
    );
  }
}

/// `IndexedStack` (durum korunur) + sekme değişince kısa solma/kayma.
class _FadeIndexedStack extends StatefulWidget {
  const _FadeIndexedStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<_FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    value: 1,
  );

  @override
  void didUpdateWidget(_FadeIndexedStack old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      if (MediaQuery.of(context).disableAnimations) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _c, curve: AppMotion.enter);
    return FadeTransition(
      opacity: curved,
      child: AnimatedBuilder(
        animation: curved,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, (1 - curved.value) * -8),
          child: child,
        ),
        child: IndexedStack(index: widget.index, children: widget.children),
      ),
    );
  }
}
