import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/item.dart';
import '../../models/item_stats.dart';
import '../../providers/stats_provider.dart';
import '../../repositories/stats_repository.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/role_guard.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_tiles.dart';

/// İstatistik ve raporlar (S-28, yalnız admin) — docs/modules/reports-statistics.md.
class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('İstatistik ve raporlar')),
    body: RoleGuard(
      allowed: const {UserRole.admin},
      child: ChangeNotifierProvider(
        create: (c) => StatsProvider(c.read<StatsRepository>()),
        child: const _Body(),
      ),
    ),
  );
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final report = context.watch<StatsProvider>();
    final stats = report.stats;
    const gap = SizedBox(height: AppSpacing.sectionGap);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
        child: StateListBody(
          // Yenilemede eski rapor görünür kalır.
          loading: report.loading && stats == null,
          error: report.error,
          onRetry: report.load,
          isEmpty: stats == null || stats.total == 0,
          emptyIcon: Icons.bar_chart,
          emptyTitle: 'Henüz ilan yok.',
          children: stats == null
              ? const []
              : [
                  StatsRow(
                    cards: [
                      _card(Icons.list_alt_outlined, 'Toplam', stats.total),
                      _card(
                        Icons.search_off,
                        'Kayıp',
                        stats.lost,
                        ActionTone.accent,
                      ),
                      _card(Icons.inventory_2_outlined, 'Bulunan', stats.found),
                    ],
                  ),
                  const SizedBox(height: 10),
                  StatsRow(
                    cards: [
                      _card(
                        Icons.pending_actions_outlined,
                        'Bekleyen',
                        stats.count(ItemStatus.pending),
                        ActionTone.neutral,
                      ),
                      _card(
                        Icons.campaign_outlined,
                        'Yayında',
                        stats.count(ItemStatus.active),
                      ),
                      _card(
                        Icons.handshake_outlined,
                        'Teslim',
                        stats.count(ItemStatus.returned),
                        ActionTone.accent,
                      ),
                    ],
                  ),
                  gap,
                  const SectionHeader('Çözülme oranı'),
                  _Resolution(stats),
                  gap,
                  const SectionHeader('Durum dağılımı'),
                  _Bars(
                    total: stats.total,
                    rows: [
                      for (final s in ItemStatus.values)
                        if (stats.count(s) > 0) (s.label, stats.count(s), null),
                    ],
                  ),
                  gap,
                  const SectionHeader('İlçe dağılımı'),
                  _Bars(total: stats.total, rows: _groups(stats.districts)),
                  gap,
                  const SectionHeader('Kategori dağılımı'),
                  _Bars(total: stats.total, rows: _groups(stats.categories)),
                  gap,
                  OutlinedButton.icon(
                    onPressed: report.loading ? null : report.load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Yenile'),
                  ),
                ],
        ),
      ),
    );
  }

  static StatCard _card(
    IconData icon,
    String label,
    int value, [
    ActionTone tone = ActionTone.primary,
  ]) => StatCard(icon, label, value, false, tone);

  static List<(String, int, String?)> _groups(List<StatGroup> groups) => [
    for (final g in groups)
      (g.name, g.total, '${g.lost} kayıp · ${g.found} bulunan'),
  ];
}

class _Resolution extends StatelessWidget {
  const _Resolution(this.stats);

  final ItemStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rate = stats.resolutionRate;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 96,
              child: Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: rate ?? 0,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    backgroundColor: scheme.primaryContainer,
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: FittedBox(
                        child: Text(
                          rate == null ? '–' : '%${(rate * 100).round()}',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                '${stats.count(ItemStatus.returned)} / ${stats.publishedFound} '
                'bulunan ilan sahibine teslim edildi',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ad, sayı ve orantılı çubuktan oluşan basit dağılım (grafik paketi yok).
class _Bars extends StatelessWidget {
  const _Bars({required this.total, required this.rows});

  final int total;
  final List<(String, int, String?)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Column(
          children: [
            for (final (name, count, note) in rows)
              MergeSemantics(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(name)),
                          Text(
                            '$count',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: total == 0 ? 0 : count / total,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      if (note != null)
                        Text(note, style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
