import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/claim_validators.dart';
import '../../models/claim_models.dart';
import '../../providers/claims_provider.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/item_card.dart';
import '../../widgets/review_card.dart';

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
        for (final (n, c) in claims.pendingClaims.indexed)
          FadeSlideIn.staggered(
            n,
            key: ValueKey(c.id),
            child: _PendingClaimCard(claim: c),
          ),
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
    final busy = context.watch<ClaimsProvider>().busy;
    return ReviewCard(
      icon: Icons.pan_tool_outlined,
      tone: ActionTone.accent,
      title: claim.itemTitle,
      subtitle:
          'Talep eden: ${claim.claimantName}'
          '${claim.createdAt == null ? '' : ' · ${formatDate(claim.createdAt!)}'}',
      actions: [
        OutlinedButton(
          onPressed: busy ? null : () => _reject(context),
          child: const Text('Reddet'),
        ),
        FilledButton(
          onPressed: busy ? null : () => _approve(context),
          child: const Text('Onayla'),
        ),
      ],
      children: [
        NoteBox('Kanıt: ${claim.evidence}'),
        if (claim.finderNote != null)
          NoteBox('Bulan notu: ${claim.finderNote}'),
      ],
    );
  }
}

/// Eşleşme önerileri kuyruğu (puan azalan).
class MatchReviewTab extends StatelessWidget {
  const MatchReviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    final claims = context.watch<ClaimsProvider>();
    return StateListBody(
      loading: claims.loading,
      error: claims.error,
      onRetry: claims.restart,
      isEmpty: claims.suggestedMatches.isEmpty,
      emptyIcon: Icons.link_off,
      emptyTitle: 'Bekleyen eşleşme yok.',
      children: [
        for (final (n, m) in claims.suggestedMatches.indexed)
          FadeSlideIn.staggered(
            n,
            key: ValueKey(m.id),
            child: ReviewCard(
              icon: Icons.link,
              title: 'Kayıp: ${m.lostTitle}',
              subtitle: 'Bulunan: ${m.foundTitle}',
              actions: [
                OutlinedButton(
                  onPressed: claims.busy ? null : () => claims.dismissMatch(m),
                  child: const Text('Yoksay'),
                ),
                FilledButton(
                  onPressed: claims.busy ? null : () => claims.confirmMatch(m),
                  child: const Text('Onayla'),
                ),
              ],
              children: [
                MatchScoreBar(m.score),
                const SizedBox(height: 8),
                MatchReasonChips(m.reasons),
              ],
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
      children: [
        for (final (n, h) in claims.openHandovers.indexed)
          FadeSlideIn.staggered(
            n,
            key: ValueKey(h.id),
            child: _HandoverCard(h: h),
          ),
      ],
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
    final claims = context.watch<ClaimsProvider>();
    final busy = claims.busy;
    return ReviewCard(
      icon: Icons.handshake_outlined,
      title: h.itemTitle,
      actions: [
        OutlinedButton(
          onPressed: busy ? null : () => _cancel(context),
          child: const Text('İptal et'),
        ),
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
      ],
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: HandoverStatusChip(h.status),
        ),
        const SizedBox(height: 8),
        if (h.method == null)
          const InfoRow(Icons.hourglass_empty, 'Taraflar henüz plan yapmadı.')
        else ...[
          InfoRow(Icons.swap_horiz, 'Yöntem: ${h.method!.label}'),
          if (h.dropOffPointName != null)
            InfoRow(Icons.place_outlined, 'Nokta: ${h.dropOffPointName}'),
          if (h.scheduledAt != null)
            InfoRow(
              Icons.event_outlined,
              'Zaman: ${formatDate(h.scheduledAt!)}',
            ),
        ],
        InfoRow(
          Icons.how_to_reg_outlined,
          'Bulan onayı: ${h.finderConfirmed ? 'var' : 'yok'} · '
          'Sahibi onayı: ${h.ownerConfirmed ? 'var' : 'yok'}',
        ),
      ],
    );
  }
}
