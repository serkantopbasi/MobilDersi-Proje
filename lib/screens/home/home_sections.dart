import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/item.dart';
import '../../providers/items_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/item_card.dart';
import '../../widgets/section_header.dart';

/// Ana sayfa bölümleri. Şartname: `docs/prompts/home-redesign.md`.

/// Karşılama: gradyan, dekoratif daireler, selam, rol hapı ve arama hapı.
class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.firstName,
    required this.roleLabel,
    required this.guest,
    required this.onSearch,
  });

  final String firstName;
  final String roleLabel;
  final bool guest;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final on = s.onPrimary;
    Widget circle(double size, double alpha) => ExcludeSemantics(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: on.withValues(alpha: alpha)),
          ),
        );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            s.primary,
            Color.alphaBlend(s.shadow.withValues(alpha: 0.38), s.primary),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: s.primary.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(children: [
        Positioned(right: -36, top: -36, child: circle(150, 0.10)),
        Positioned(right: 40, bottom: -50, child: circle(110, 0.07)),
        Positioned(left: -30, bottom: 60, child: circle(80, 0.06)),
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  guest ? 'Hoş geldin' : 'Merhaba, $firstName',
                  style: theme.textTheme.headlineMedium
                      ?.copyWith(color: on, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 6),
              Text('Kaybolanlar bulunsun, bulunanlar sahibine ulaşsın.',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: on.withValues(alpha: 0.88))),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: on.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(roleLabel,
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: on, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 18),
              _SearchPill(onTap: onSearch),
            ],
          ),
        ),
      ]),
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Eşya ara',
      excludeSemantics: true,
      child: Material(
        color: s.surfaceContainerLowest,
        shape: const StadiumBorder(),
        elevation: 3,
        shadowColor: s.shadow.withValues(alpha: 0.3),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(children: [
                Icon(Icons.search, color: s.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Kayıp ya da bulunan eşya ara…',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: s.onSurfaceVariant)),
                ),
                Icon(Icons.tune, size: 20, color: s.outline),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Yayındaki / Kayıp / Bulunan sayıları (sayaç animasyonlu).
class HomeStats extends StatelessWidget {
  const HomeStats({
    super.key,
    required this.total,
    required this.lost,
    required this.found,
    required this.loading,
  });

  final int total;
  final int lost;
  final int found;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
            child: _StatCard(Icons.campaign_outlined, 'Yayında', total,
                loading, ActionTone.primary)),
        const SizedBox(width: 10),
        Expanded(
            child: _StatCard(Icons.search_off, 'Kayıp', lost, loading,
                ActionTone.accent)),
        const SizedBox(width: 10),
        Expanded(
            child: _StatCard(Icons.inventory_2_outlined, 'Bulunan', found,
                loading, ActionTone.neutral)),
      ]),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.icon, this.label, this.value, this.loading, this.tone);

  final IconData icon;
  final String label;
  final int value;
  final bool loading;
  final ActionTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(icon, tone: tone, size: 34),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: loading
                  ? Text('–', style: style)
                  : _CountUp(value: value, style: style),
            ),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _CountUp extends StatelessWidget {
  const _CountUp({required this.value, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) {
      return Text('$value', style: style);
    }
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: value),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text('$v', style: style),
    );
  }
}

/// En yeni yayındaki ilanlar: yükleniyor / hata / boş / dolu.
class RecentItemsSection extends StatelessWidget {
  const RecentItemsSection({
    super.key,
    required this.onSeeAll,
    required this.onOpenItem,
  });

  final VoidCallback onSeeAll;
  final void Function(Item) onOpenItem;

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final ref = context.watch<ReferenceProvider>();
    final recent = items.recent(3);
    final Widget body;
    if (items.loading) {
      body = Column(children: const [
        _SkeletonCard(),
        _SkeletonCard(),
        _SkeletonCard(),
      ]);
    } else if (items.error != null && recent.isEmpty) {
      body = ErrorBanner(message: items.error!);
    } else if (recent.isEmpty) {
      body = const _EmptyRecent();
    } else {
      body = Column(children: [
        for (final i in recent)
          ItemCard(
            item: i,
            categoryIconKey: ref.categoryIconKey(i.categoryId),
            onTap: () => onOpenItem(i),
          ),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(
        'Son ilanlar',
        trailing: TextButton(onPressed: onSeeAll, child: const Text('Tümünü gör')),
      ),
      body,
    ]);
  }
}

class _EmptyRecent extends StatelessWidget {
  const _EmptyRecent();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(children: [
          const IconBadge(Icons.inbox_outlined, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Henüz yayında ilan yok.',
                    style: theme.textTheme.titleMedium),
                Text('İlk ilanlar yayınlandığında burada görünecek.',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

/// Yüklenirken gösterilen statik iskelet kart (sonsuz animasyon yok).
class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget bar(double w, double h) => Container(
        width: w,
        height: h,
        decoration:
            BoxDecoration(color: c, borderRadius: BorderRadius.circular(6)));
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.listGap),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: c, borderRadius: BorderRadius.circular(14))),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(60, 14),
                  const SizedBox(height: 10),
                  bar(160, 16),
                  const SizedBox(height: 8),
                  bar(110, 12),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// "Nasıl çalışır?": Bildir → Eşleş → Teslim et.
class HowItWorks extends StatelessWidget {
  const HowItWorks({super.key});

  static const _steps = [
    (Icons.campaign_outlined, 'Bildir',
        'Kaybettiğin ya da bulduğun eşyayı ilan olarak ekle.'),
    (Icons.link, 'Eşleş',
        'Sistem ve moderatörler ilanları ve talepleri eşleştirir.'),
    (Icons.verified_outlined, 'Teslim et',
        'Eşya, güvenli bir teslim noktasında sahibine ulaşır.'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionHeader('Nasıl çalışır?'),
      Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Column(children: [
            for (final (i, step) in _steps.indexed)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 32,
                      child: Column(children: [
                        ExcludeSemantics(
                          child: Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                                color: s.primary, shape: BoxShape.circle),
                            child: Text('${i + 1}',
                                style: TextStyle(
                                    color: s.onPrimary,
                                    fontWeight: FontWeight.w800)),
                          ),
                        ),
                        if (i < _steps.length - 1)
                          Expanded(
                            child: Center(
                              child: Container(
                                  width: 2,
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  color: s.outlineVariant),
                            ),
                          ),
                      ]),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(step.$1, size: 18, color: s.primary),
                              const SizedBox(width: 6),
                              Text(step.$2,
                                  style: theme.textTheme.titleMedium),
                            ]),
                            const SizedBox(height: 2),
                            Text(step.$3,
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color: s.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ]),
        ),
      ),
    ]);
  }
}
