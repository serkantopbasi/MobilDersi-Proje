import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/role_access.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/empty_state.dart';
import '../claims/claims_screen.dart';
import '../claims/match_suggestions_screen.dart';
import '../items/my_items_screen.dart';
import '../reference/drop_off_points_screen.dart';

class _DashboardCard {
  const _DashboardCard(this.icon, this.title, [this.tab]);

  final IconData icon;
  final String title;

  /// Dokununca geçilecek sekme; null ise "yakında" bildirimi gösterilir.
  final AppTab? tab;
}

/// Ana sayfa / panel (S-05): karşılama ve role göre eylem kartları.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenTab});

  /// Kart bir sekmeye bağlıysa kabuğa o sekmeyi açtırır.
  final void Function(AppTab tab) onOpenTab;

  static const _myItemsTitle = 'İlanlarım';
  static const _myItems =
      _DashboardCard(Icons.list_alt_outlined, _myItemsTitle);
  static const _claimsTitle = 'Taleplerim';
  static const _claims =
      _DashboardCard(Icons.assignment_outlined, _claimsTitle);
  static const _matchesTitle = 'Eşleşme önerilerim';
  static const _matches =
      _DashboardCard(Icons.link, _matchesTitle);
  static const _dropOffTitle = 'Teslim noktaları';
  static const _dropOff =
      _DashboardCard(Icons.place_outlined, _dropOffTitle);

  static const _cards = <UserRole, List<_DashboardCard>>{
    UserRole.user: [
      _DashboardCard(Icons.search_off, 'Kayıp ilanı ver', AppTab.create),
      _DashboardCard(
          Icons.inventory_2_outlined, 'Bulunan eşya ilanı ver', AppTab.create),
      _myItems,
      _claims,
      _matches,
      _dropOff,
    ],
    UserRole.viewer: [
      _DashboardCard(Icons.search, 'İlanlara göz at', AppTab.items),
      _dropOff,
    ],
    UserRole.moderator: [
      _DashboardCard(Icons.pending_actions_outlined, 'Onay bekleyen ilanlar',
          AppTab.moderation),
      _DashboardCard(
          Icons.verified_user_outlined, 'Talepler', AppTab.moderation),
      _DashboardCard(Icons.flag_outlined, 'Şikayetler', AppTab.moderation),
      _myItems,
      _claims,
      _matches,
      _dropOff,
    ],
    UserRole.admin: [
      _DashboardCard(Icons.group_outlined, 'Kullanıcılar', AppTab.admin),
      _DashboardCard(Icons.tune, 'Tanımlar', AppTab.admin),
      _DashboardCard(Icons.bar_chart, 'Raporlar', AppTab.admin),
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
            icon: Icons.person_off_outlined, title: 'Profil bulunamadı.'),
      );
    }
    final theme = Theme.of(context);
    final firstName = profile.displayName.trim().split(RegExp(r'\s+')).first;
    return Scaffold(
      appBar: AppBar(title: const Text('Bulan Var')),
      body: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              Semantics(
                header: true,
                child: Text('Merhaba, $firstName',
                    style: theme.textTheme.headlineSmall),
              ),
              const SizedBox(height: AppSpacing.buttonGap),
              Align(
                alignment: Alignment.centerLeft,
                child: Chip(label: Text(profile.role.label)),
              ),
              const SizedBox(height: AppSpacing.fieldGap),
              for (final card in _cards[profile.role]!)
                Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.buttonGap),
                  child: ListTile(
                    leading: Icon(card.icon, color: theme.colorScheme.primary),
                    title: Text(card.title),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      if (card.tab != null) {
                        onOpenTab(card.tab!);
                      } else if (card.title == _myItemsTitle) {
                        Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => const MyItemsScreen()));
                      } else if (card.title == _claimsTitle) {
                        Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => const ClaimsScreen()));
                      } else if (card.title == _matchesTitle) {
                        Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => const MatchSuggestionsScreen()));
                      } else if (card.title == _dropOffTitle) {
                        Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => const DropOffPointsScreen()));
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Bu bölüm yakında eklenecek.')),
                        );
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
