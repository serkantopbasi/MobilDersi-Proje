import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../admin/audit_log_screen.dart';

import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../providers/chat_reports_provider.dart';
import '../../providers/claims_provider.dart';
import '../../providers/items_provider.dart';
import '../../providers/reference_provider.dart';
import '../../providers/reports_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/item_card.dart';
import '../../widgets/role_guard.dart';
import '../items/item_detail_screen.dart';
import 'claim_review_tabs.dart';
import 'report_review_tab.dart';

/// Moderasyon: İlanlar (S-21, en eski önce) · Talepler · Eşleşmeler · Teslimler (S-22/S-23).
class ModerationScreen extends StatelessWidget {
  const ModerationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowed: const {UserRole.moderator, UserRole.admin},
      fallback: Scaffold(
        appBar: AppBar(title: const Text('Moderasyon')),
        body: const EmptyState(
          icon: Icons.lock_outline,
          title: 'Bu sayfaya erişim izniniz yok.',
        ),
      ),
      child: const _Hub(),
    );
  }
}

class _Hub extends StatelessWidget {
  const _Hub();

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final claims = context.watch<ClaimsProvider>();
    final reports = context.watch<ReportsProvider?>();
    final chatReports = context.watch<ChatReportsProvider?>();
    String label(String t, int n) => n > 0 ? '$t ($n)' : t;
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Moderasyon (${items.pendingItems.length})'),
          actions: [
            IconButton(
              tooltip: 'İşlem günlüğü',
              icon: const Icon(Icons.history),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AuditLogScreen()),
              ),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              const Tab(text: 'İlanlar'),
              Tab(text: label('Talepler', claims.pendingClaims.length)),
              Tab(text: label('Eşleşmeler', claims.suggestedMatches.length)),
              Tab(text: label('Teslimler', claims.openHandovers.length)),
              Tab(
                text: label(
                  'Şikayetler',
                  (reports?.grouped.length ?? 0) +
                      (chatReports?.grouped.length ?? 0),
                ),
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _Queue(),
            ClaimReviewTab(),
            MatchReviewTab(),
            HandoverReviewTab(),
            ReportReviewTab(),
          ],
        ),
      ),
    );
  }
}

class _Queue extends StatelessWidget {
  const _Queue();

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final ref = context.watch<ReferenceProvider>();
    Widget body;
    if (items.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (items.error != null && items.pendingItems.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ErrorBanner(message: items.error!),
            const SizedBox(height: AppSpacing.fieldGap),
            OutlinedButton(
              onPressed: items.restart,
              child: const Text('Yeniden dene'),
            ),
          ],
        ),
      );
    } else if (items.pendingItems.isEmpty) {
      body = const EmptyState(
        icon: Icons.task_alt,
        title: 'Onay bekleyen ilan yok.',
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.all(AppSpacing.fieldGap),
        children: [
          for (final (n, i) in items.pendingItems.indexed)
            FadeSlideIn.staggered(
              n,
              key: ValueKey(i.id),
              child: ItemCard(
                item: i,
                showStatus: true,
                categoryIconKey: ref.categoryIconKey(i.categoryId),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ItemDetailScreen(itemId: i.id),
                  ),
                ),
              ),
            ),
        ],
      );
    }
    return body;
  }
}
