import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/claim_validators.dart';
import '../../models/claim_models.dart';
import '../../providers/claims_provider.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/item_card.dart';

/// S-22: bekleyen sahiplik talepleri (en eski önce).
class ClaimReviewTab extends StatelessWidget {
  const ClaimReviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    final claims = context.watch<ClaimsProvider>();
    return StateListBody(
      loading: claims.loading,
      error: claims.error,
      onRetry: claims.restart,
      isEmpty: claims.pendingClaims.isEmpty,
      emptyIcon: Icons.task_alt,
      emptyTitle: 'Bekleyen talep yok.',
      children: [
        for (final c in claims.pendingClaims) _PendingClaimCard(claim: c),
      ],
    );
  }
}

class _PendingClaimCard extends StatelessWidget {
  const _PendingClaimCard({required this.claim});

  final Claim claim;

  Future<void> _approve(BuildContext context) async {
    final claims = context.read<ClaimsProvider>();
    if (!await confirmDialog(
      context,
      title: 'Talep onaylansın mı?',
      message:
          'Onaylanırsa ilan "Eşleşti" durumuna geçer ve teslim süreci başlar.',
      action: 'Onayla',
    )) {
      return;
    }
    await claims.approveClaim(claim);
  }

  Future<void> _reject(BuildContext context) async {
    final claims = context.read<ClaimsProvider>();
    final note = await showNoteDialog(
      context,
      title: 'Ret gerekçesi',
      label: 'Gerekçe (talep sahibine gösterilir)',
      validator: validateDecisionNote,
      action: 'Reddet',
    );
    if (note == null) return;
    await claims.rejectClaim(claim, note);
  }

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
            const SizedBox(height: 2),
            Text(
              'Talep eden: ${claim.claimantName}'
              '${claim.createdAt == null ? '' : ' · ${formatDate(claim.createdAt!)}'}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text('Kanıt: ${claim.evidence}'),
            if (claim.finderNote != null) ...[
              const SizedBox(height: 4),
              Text(
                'Bulan notu: ${claim.finderNote}',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: busy ? null : () => _approve(context),
                  child: const Text('Onayla'),
                ),
                OutlinedButton(
                  onPressed: busy ? null : () => _reject(context),
                  child: const Text('Reddet'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Eşleşme önerileri kuyruğu (puan azalan).
class MatchReviewTab extends StatelessWidget {
  const MatchReviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    final claims = context.watch<ClaimsProvider>();
    final theme = Theme.of(context);
    return StateListBody(
      loading: claims.loading,
      error: claims.error,
      onRetry: claims.restart,
      isEmpty: claims.suggestedMatches.isEmpty,
      emptyIcon: Icons.link_off,
      emptyTitle: 'Bekleyen eşleşme yok.',
      children: [
        for (final m in claims.suggestedMatches)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kayıp: ${m.lostTitle}',
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    'Bulunan: ${m.foundTitle}',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  MatchScoreBar(m.score),
                  const SizedBox(height: 8),
                  MatchReasonChips(m.reasons),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton(
                        onPressed: claims.busy
                            ? null
                            : () => claims.confirmMatch(m),
                        child: const Text('Onayla'),
                      ),
                      OutlinedButton(
                        onPressed: claims.busy
                            ? null
                            : () => claims.dismissMatch(m),
                        child: const Text('Yoksay'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// S-23: tamamlanmamış teslimler.
class HandoverReviewTab extends StatelessWidget {
  const HandoverReviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    final claims = context.watch<ClaimsProvider>();
    return StateListBody(
      loading: claims.loading,
      error: claims.error,
      onRetry: claims.restart,
      isEmpty: claims.openHandovers.isEmpty,
      emptyIcon: Icons.local_shipping_outlined,
      emptyTitle: 'Açık teslim yok.',
      children: [for (final h in claims.openHandovers) _HandoverCard(h: h)],
    );
  }
}

class _HandoverCard extends StatelessWidget {
  const _HandoverCard({required this.h});

  final Handover h;

  Future<void> _complete(BuildContext context) async {
    final claims = context.read<ClaimsProvider>();
    if (!await confirmDialog(
      context,
      title: 'Teslim tamamlansın mı?',
      message: 'İlan "Teslim edildi" durumuna geçer. Bu işlem geri alınamaz.',
      action: 'Tamamla',
    )) {
      return;
    }
    await claims.completeHandover(h);
  }

  Future<void> _cancel(BuildContext context) async {
    final claims = context.read<ClaimsProvider>();
    final note = await showNoteDialog(
      context,
      title: 'Teslim iptal edilsin mi?',
      label: 'Gerekçe',
      validator: validateDecisionNote,
      action: 'İptal et',
    );
    if (note == null) return;
    await claims.cancelHandover(h, note);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final claims = context.watch<ClaimsProvider>();
    final busy = claims.busy;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(h.itemTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            HandoverStatusChip(h.status),
            const SizedBox(height: 8),
            if (h.method == null)
              const Text('Taraflar henüz plan yapmadı.')
            else ...[
              Text('Yöntem: ${h.method!.label}'),
              if (h.dropOffPointName != null)
                Text('Nokta: ${h.dropOffPointName}'),
              if (h.scheduledAt != null)
                Text('Zaman: ${formatDate(h.scheduledAt!)}'),
            ],
            Text(
              'Bulan onayı: ${h.finderConfirmed ? 'var' : 'yok'} · '
              'Sahibi onayı: ${h.ownerConfirmed ? 'var' : 'yok'}',
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (h.method == HandoverMethod.direct &&
                    h.status == HandoverStatus.scheduled &&
                    !h.directApproved)
                  FilledButton(
                    onPressed: busy ? null : () => claims.approveDirect(h),
                    child: const Text('Buluşmayı onayla'),
                  ),
                if (h.isReadyToComplete)
                  FilledButton(
                    onPressed: busy ? null : () => _complete(context),
                    child: const Text('Teslimi tamamla'),
                  ),
                OutlinedButton(
                  onPressed: busy ? null : () => _cancel(context),
                  child: const Text('İptal et'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
