import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/role_access.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../claims/claims_screen.dart';
import '../claims/match_suggestions_screen.dart';
import '../items/my_items_screen.dart';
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
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenTab});

  /// Kart bir sekmeye bağlıysa kabuğa o sekmeyi açtırır.
  final void Function(AppTab tab) onOpenTab;

  static const _myItemsTitle = 'İlanlarım';
  static const _myItems = _DashboardCard(
    Icons.list_alt_outlined,
    _myItemsTitle,
  );
  static const _claimsTitle = 'Taleplerim';
  static const _claims = _DashboardCard(
    Icons.assignment_outlined,
    _claimsTitle,
  );
  static const _matchesTitle = 'Eşleşme önerilerim';
  static const _matches = _DashboardCard(Icons.link, _matchesTitle);
  static const _dropOffTitle = 'Teslim noktaları';
  static const _dropOff = _DashboardCard(Icons.place_outlined, _dropOffTitle);

  static const _cards = <UserRole, List<_DashboardCard>>{
    UserRole.user: [
      _DashboardCard(
        Icons.search_off,
        'Kayıp ilanı ver',
        AppTab.create,
        ActionTone.accent,
      ),
      _DashboardCard(
        Icons.inventory_2_outlined,
        'Bulunan eşya ilanı ver',
        AppTab.create,
        ActionTone.primary,
      ),
      _myItems,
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
        'Raporlar',
        AppTab.admin,
        ActionTone.primary,
      ),
      _myItems,
      _claims,
      _matches,
      _dropOff,
    ],
  };

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().profile;
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bulan Var')),
        body: const EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Profil bulunamadı.',
        ),
      );
    }
    final firstName = profile.displayName.trim().split(RegExp(r'\s+')).first;
    final staff =
        profile.role == UserRole.moderator || profile.role == UserRole.admin;

    void open(_DashboardCard card) {
      if (card.tab != null) {
        onOpenTab(card.tab!);
      } else if (card.title == _myItemsTitle) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const MyItemsScreen()));
      } else if (card.title == _claimsTitle) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const ClaimsScreen()));
      } else if (card.title == _matchesTitle) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const MatchSuggestionsScreen(),
          ),
        );
      } else if (card.title == _dropOffTitle) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const DropOffPointsScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bu bölüm yakında eklenecek.')),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Bulan Var')),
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
              _Hero(firstName: firstName, roleLabel: profile.role.label),
              const SizedBox(height: AppSpacing.sectionGap),
              SectionHeader(staff ? 'Hızlı erişim' : 'Neler yapmak istersin?'),
              ActionGrid(
                children: [
                  for (final card in _cards[profile.role]!)
                    ActionCard(
                      icon: card.icon,
                      title: card.title,
                      tone: card.tone,
                      onTap: () => open(card),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Karşılama kartı: marka renginde gradyan, ilk ad ve rol hapı.
class _Hero extends StatelessWidget {
  const _Hero({required this.firstName, required this.roleLabel});

  final String firstName;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final onHero = scheme.onPrimary;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary,
            Color.alphaBlend(
              scheme.shadow.withValues(alpha: 0.35),
              scheme.primary,
            ),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            bottom: -16,
            child: ExcludeSemantics(
              child: Icon(
                Icons.travel_explore,
                size: 120,
                color: onHero.withValues(alpha: 0.14),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Merhaba, $firstName',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: onHero,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Kaybolanlar bulunsun, bulunanlar sahibine ulaşsın.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: onHero.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: onHero.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    roleLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: onHero,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
