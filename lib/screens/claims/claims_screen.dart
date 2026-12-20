import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/claim_validators.dart';
import '../../models/claim_models.dart';
import '../../providers/claims_provider.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/item_card.dart';
import 'handover_screen.dart';

/// Taleplerim ve gelen talepler (S-15).
class ClaimsScreen extends StatelessWidget {
  const ClaimsScreen({super.key, this.initialTab = 0});

  /// 0: Taleplerim, 1: Gelen talepler.
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final claims = context.watch<ClaimsProvider>();
    final pending = claims.pendingIncomingCount;
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Talepler'),
          bottom: TabBar(
            tabs: [
              const Tab(text: 'Taleplerim'),
              Tab(
                text: pending > 0
                    ? 'Gelen talepler ($pending)'
                    : 'Gelen talepler',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            StateListBody(
              loading: claims.loading,
              error: claims.error,
              onRetry: claims.restart,
              isEmpty: claims.myClaims.isEmpty,
              emptyIcon: Icons.assignment_outlined,
              emptyTitle: 'Henüz talep yok.',
              children: [
                for (final c in claims.myClaims)
                  _ClaimCard(claim: c, incoming: false),
              ],
            ),
            StateListBody(
              loading: claims.loading,
              error: claims.error,
              onRetry: claims.restart,
              isEmpty: claims.incomingClaims.isEmpty,
              emptyIcon: Icons.move_to_inbox_outlined,
              emptyTitle: 'Henüz gelen talep yok.',
              children: [
                for (final c in claims.incomingClaims)
                  _ClaimCard(claim: c, incoming: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({required this.claim, required this.incoming});

  final Claim claim;
  final bool incoming;

  Future<void> _withdraw(BuildContext context) async {
    final claims = context.read<ClaimsProvider>();
    if (!await confirmDialog(
      context,
      title: 'Talep geri çekilsin mi?',
      message: 'Geri çekilen talep yeniden açılamaz.',
      action: 'Geri çek',
    )) {
      return;
    }
    await claims.withdrawClaim(claim);
  }

  Future<void> _note(BuildContext context) async {
    final claims = context.read<ClaimsProvider>();
    final note = await showNoteDialog(
      context,
      title: 'Not yaz',
      label: 'Moderatöre notunuz',
      validator: validateFinderNote,
      action: 'Kaydet',
    );
    if (note == null) return;
    await claims.setFinderNote(claim, note);
  }

  void _openHandover(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => HandoverScreen(handoverId: claim.id),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final busy = context.watch<ClaimsProvider>().busy;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(claim.itemTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ClaimStatusChip(claim.status),
                if (claim.createdAt != null)
                  Text(
                    formatDate(claim.createdAt!),
                    style: theme.textTheme.bodySmall,
                  ),
                if (incoming)
                  Text(
                    'Talep eden: ${claim.claimantName}',
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
            if (incoming) ...[
              const SizedBox(height: 8),
              Text(
                'Kanıt: ${claim.evidence}',
                style: theme.textTheme.bodyMedium,
              ),
            ],
            if (claim.finderNote != null) ...[
              const SizedBox(height: 4),
              Text(
                'Bulan notu: ${claim.finderNote}',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (claim.status == ClaimStatus.rejected &&
                claim.decisionNote != null) ...[
              const SizedBox(height: 4),
              Text(
                'Ret gerekçesi: ${claim.decisionNote}',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (incoming && claim.status == ClaimStatus.pending) ...[
              const SizedBox(height: 4),
              Text(
                'Moderatör kararı bekleniyor.',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (!incoming && claim.status == ClaimStatus.pending)
                  OutlinedButton(
                    onPressed: busy ? null : () => _withdraw(context),
                    child: const Text('Geri çek'),
                  ),
                if (incoming && claim.status == ClaimStatus.pending)
                  OutlinedButton(
                    onPressed: busy ? null : () => _note(context),
                    child: const Text('Not yaz'),
                  ),
                if (claim.status == ClaimStatus.approved)
                  FilledButton(
                    onPressed: () => _openHandover(context),
                    child: const Text('Teslim planı'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
