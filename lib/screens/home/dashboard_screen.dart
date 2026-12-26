import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../items/favorites_screen.dart';

import '../../core/app_theme.dart';
import '../../core/role_access.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/action_tile.dart';
import '../../models/item.dart';
import '../../providers/items_provider.dart';
import '../../providers/role_permissions_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/guest_invite.dart';
import '../../widgets/section_header.dart';
import '../admin/statistics_screen.dart';
import '../claims/claims_screen.dart';
import '../claims/match_suggestions_screen.dart';
import '../items/item_detail_screen.dart';
import '../items/item_form_screen.dart';
import '../items/my_items_screen.dart';
import 'home_sections.dart';
import '../reference/drop_off_points_screen.dart';

class _DashboardCard {
  const _DashboardCard(
    this.icon,
    this.title, [
    this.tab,
    this.tone = ActionTone.neutral,
  ]);

  final IconData icon;
  final String title;
  final ActionTone tone;

  /// Dokununca geçilecek sekme; null ise "yakında" bildirimi gösterilir.
  final AppTab? tab;
}

/// Ana sayfa / panel (S-05): karşılama ve role göre eylem kartları.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onOpenTab});

  /// Kart bir sekmeye bağlıysa kabuğa o sekmeyi açtırır.
  final void Function(AppTab tab) onOpenTab;

  static const _lostFormTitle = 'Kayıp ilanı ver';
  static const _foundFormTitle = 'Bulunan eşya ilanı ver';
  // Sekme değil, doğru türle önceden seçilmiş form sayfası açar (user-role.md §5).
  static const _lostForm = _DashboardCard(
    Icons.search_off,
    _lostFormTitle,
    null,
    ActionTone.accent,
  );
  static const _foundForm = _DashboardCard(
    Icons.inventory_2_outlined,
    _foundFormTitle,
    null,
    ActionTone.primary,
  );
  static const _myItemsTitle = 'İlanlarım';
  static const _myItems = _DashboardCard(
    Icons.list_alt_outlined,
    _myItemsTitle,
  );
  static const _favoritesTitle = 'Favorilerim';
  static const _favorites = _DashboardCard(
    Icons.favorite_border,
    _favoritesTitle,
  );
  static const _claimsTitle = 'Taleplerim';
  static const _claims = _DashboardCard(
    Icons.assignment_outlined,
    _claimsTitle,
  );
  static const _matchesTitle = 'Eşleşme önerilerim';
  static const _matches = _DashboardCard(Icons.link, _matchesTitle);
  static const _reportsTitle = 'Raporlar';
  static const _dropOffTitle = 'Teslim noktaları';
  static const _dropOff = _DashboardCard(Icons.place_outlined, _dropOffTitle);

  static const _cards = <UserRole, List<_DashboardCard>>{
    UserRole.user: [
      _lostForm,
      _foundForm,
      _myItems,
      _favorites,
      _claims,
      _matches,
      _dropOff,
    ],
    UserRole.viewer: [
      _DashboardCard(
        Icons.search,
        'İlanlara göz at',
        AppTab.items,
        ActionTone.primary,
      ),
      _dropOff,
    ],
    UserRole.moderator: [
      _DashboardCard(
        Icons.pending_actions_outlined,
        'Onay bekleyen ilanlar',
        AppTab.moderation,
        ActionTone.accent,
      ),
      _DashboardCard(
        Icons.verified_user_outlined,
        'Talepler',
        AppTab.moderation,
        ActionTone.primary,
      ),
      _DashboardCard(
        Icons.flag_outlined,
        'Şikayetler',
        AppTab.moderation,
        ActionTone.primary,
      ),
      _myItems,
      _favorites,
      _claims,
      _matches,
      _dropOff,
    ],
    UserRole.admin: [
      _DashboardCard(
        Icons.group_outlined,
        'Kullanıcılar',
        AppTab.admin,
        ActionTone.primary,
      ),
      _DashboardCard(Icons.tune, 'Tanımlar', AppTab.admin, ActionTone.primary),
      _DashboardCard(
        Icons.bar_chart,
        _reportsTitle,
        null,
        ActionTone.primary,
      ),
      _myItems,
      _favorites,
      _claims,
      _matches,
      _dropOff,
    ],
  };

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final guest = profile == null && auth.isGuest;
    if (profile == null && !guest) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bulan Var')),
        body: const EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Profil bulunamadı.',
        ),
      );
    }
    final role = profile?.role ?? UserRole.viewer;
    final firstName = guest
        ? ''
        : profile!.displayName.trim().split(RegExp(r'\s+')).first;
    final staff = role == UserRole.moderator || role == UserRole.admin;
    // Kapatılan menüye giden kartlar da gizlenir (admin.md §6).
    final permissions = context.watch<RolePermissionsProvider?>();
    final cards = [
      for (final c in DashboardScreen._cards[role]!)
        if (permissions?.isVisible(
              role,
              c.title == DashboardScreen._lostFormTitle ||
                      c.title == DashboardScreen._foundFormTitle
                  ? AppTab.create
                  : c.tab ?? AppTab.home,
            ) ??
            true)
          c,
    ];

    void open(_DashboardCard card) {
      if (card.tab != null) {
        widget.onOpenTab(card.tab!);
      } else if (card.title == DashboardScreen._lostFormTitle ||
          card.title == DashboardScreen._foundFormTitle) {
        final lost = card.title == DashboardScreen._lostFormTitle;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ItemFormScreen(
              initialType: lost ? ItemType.lost : ItemType.found,
            ),
          ),
        );
      } else if (card.title == DashboardScreen._myItemsTitle) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const MyItemsScreen()));
      } else if (card.title == DashboardScreen._favoritesTitle) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const FavoritesScreen()),
        );
      } else if (card.title == DashboardScreen._claimsTitle) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const ClaimsScreen()));
      } else if (card.title == DashboardScreen._matchesTitle) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const MatchSuggestionsScreen(),
          ),
        );
      } else if (card.title == DashboardScreen._reportsTitle) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const StatisticsScreen()),
        );
      } else if (card.title == DashboardScreen._dropOffTitle) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const DropOffPointsScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bu bölüm yakında eklenecek.')),
        );
      }
    }

    final items = context.watch<ItemsProvider>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        actions: [if (guest) const GuestJoinAction()],
        titleSpacing: AppSpacing.fieldGap,
        title: Row(
          children: [
            ExcludeSemantics(
              child: Image.asset('assets/logo/logo.png', height: 38),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'Bulan Var',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.primary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.fieldGap,
              4,
              AppSpacing.fieldGap,
              AppSpacing.sectionGap,
            ),
            children: [
              FadeSlideIn.staggered(
                0,
                child: HomeHero(
                  firstName: firstName,
                  roleLabel: guest ? 'Misafir' : role.label,
                  guest: guest,
                  onSearch: () => widget.onOpenTab(AppTab.items),
                ),
              ),
              const SizedBox(height: AppSpacing.fieldGap),
              FadeSlideIn.staggered(
                1,
                child: HomeStats(
                  total: items.activeCount,
                  lost: items.countOf(ItemType.lost),
                  found: items.countOf(ItemType.found),
                  loading: items.loading,
                ),
              ),
              const SizedBox(height: AppSpacing.sectionGap),
              FadeSlideIn.staggered(
                3,
                child: SectionHeader(
                  staff ? 'Hızlı erişim' : 'Neler yapmak istersin?',
                ),
              ),
              ActionGrid(
                children: [
                  for (final (i, card) in cards.indexed)
                    FadeSlideIn.staggered(
                      i + 4,
                      child: ActionCard(
                        icon: card.icon,
                        title: card.title,
                        tone: card.tone,
                        onTap: () => open(card),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sectionGap),
              FadeSlideIn.staggered(
                AppMotion.maxStaggered - 1,
                child: RecentItemsSection(
                  onSeeAll: () => widget.onOpenTab(AppTab.items),
                  onOpenItem: (i) => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ItemDetailScreen(itemId: i.id),
                    ),
                  ),
                ),
              ),
              if (!staff) ...[
                const SizedBox(height: AppSpacing.sectionGap),
                const HowItWorks(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
