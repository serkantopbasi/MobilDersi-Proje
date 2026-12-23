import 'package:flutter/material.dart';

import '../core/match_scoring.dart';
import '../models/claim_models.dart';
import 'empty_state.dart';
import 'error_banner.dart';

/// İkon + metin taşıyan küçük durum rozeti (renk tek başına bilgi taşımaz).
class _Badge extends StatelessWidget {
  const _Badge(this.label, this.icon, this.bg, this.fg);

  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Durum: $label',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    ),
  );
}

class ClaimStatusChip extends StatelessWidget {
  const ClaimStatusChip(this.status, {super.key});

  final ClaimStatus status;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final (icon, bg, fg) = switch (status) {
      ClaimStatus.pending => (
        Icons.hourglass_empty,
        s.tertiaryContainer,
        s.onTertiaryContainer,
      ),
      ClaimStatus.approved => (
        Icons.check_circle_outline,
        s.primaryContainer,
        s.onPrimaryContainer,
      ),
      ClaimStatus.rejected => (
        Icons.block,
        s.errorContainer,
        s.onErrorContainer,
      ),
      ClaimStatus.withdrawn => (
        Icons.undo,
        s.surfaceContainerHighest,
        s.onSurfaceVariant,
      ),
    };
    return _Badge(status.label, icon, bg, fg);
  }
}

class HandoverStatusChip extends StatelessWidget {
  const HandoverStatusChip(this.status, {super.key});

  final HandoverStatus status;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final (icon, bg, fg) = switch (status) {
      HandoverStatus.planning => (
        Icons.edit_calendar_outlined,
        s.tertiaryContainer,
        s.onTertiaryContainer,
      ),
      HandoverStatus.scheduled => (
        Icons.event_available_outlined,
        s.secondaryContainer,
        s.onSecondaryContainer,
      ),
      HandoverStatus.completed => (
        Icons.verified_outlined,
        s.primaryContainer,
        s.onPrimaryContainer,
      ),
      HandoverStatus.cancelled => (
        Icons.block,
        s.errorContainer,
        s.onErrorContainer,
      ),
    };
    return _Badge(status.label, icon, bg, fg);
  }
}

/// Puan çubuğu: yalnız renk değil "%NN uyum" metni de taşır (azami puan 110).
class MatchScoreBar extends StatelessWidget {
  const MatchScoreBar(this.score, {super.key});

  final int score;

  @override
  Widget build(BuildContext context) {
    final pct = (score * 100 / 110).round().clamp(0, 100);
    return Semantics(
      label: 'Uyum yüzde $pct',
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: pct / 100, minHeight: 8),
            ),
          ),
          const SizedBox(width: 8),
          Text('%$pct uyum', style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}

/// Eşleşme nedenlerini çip olarak gösterir.
class MatchReasonChips extends StatelessWidget {
  const MatchReasonChips(this.reasons, {super.key});

  final List<String> reasons;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      for (final r in reasons)
        Chip(
          label: Text(matchReasonLabel(r)),
          visualDensity: VisualDensity.compact,
        ),
    ],
  );
}

/// Dört durumlu liste gövdesi: yükleniyor, hata, boş, dolu.
class StateListBody extends StatelessWidget {
  const StateListBody({
    super.key,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.isEmpty,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.children,
    this.padding = const EdgeInsets.all(16),
  });

  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final bool isEmpty;
  final IconData emptyIcon;
  final String emptyTitle;
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (isEmpty && error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ErrorBanner(message: error!),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Yeniden dene'),
            ),
          ],
        ),
      );
    }
    if (isEmpty) return EmptyState(icon: emptyIcon, title: emptyTitle);
    return ListView(
      padding: padding,
      children: [
        if (error != null) ...[
          ErrorBanner(message: error!),
          const SizedBox(height: 12),
        ],
        ...children,
      ],
    );
  }
}

/// Tek alanlı gerekçe/not penceresi; iptalde `null` döner.
Future<String?> showNoteDialog(
  BuildContext context, {
  required String title,
  required String label,
  required String? Function(String?) validator,
  required String action,
}) => showDialog<String>(
  context: context,
  builder: (_) => _NoteDialog(
    title: title,
    label: label,
    validator: validator,
    action: action,
  ),
);

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({
    required this.title,
    required this.label,
    required this.validator,
    required this.action,
  });

  final String title;
  final String label;
  final String? Function(String?) validator;
  final String action;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _key = GlobalKey<FormState>();
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Form(
      key: _key,
      child: TextFormField(
        controller: _c,
        autofocus: true,
        maxLines: 3,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: InputDecoration(labelText: widget.label),
        validator: widget.validator,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Vazgeç'),
      ),
      FilledButton(
        onPressed: () {
          if (_key.currentState!.validate()) {
            Navigator.pop(context, _c.text);
          }
        },
        child: Text(widget.action),
      ),
    ],
  );
}

/// Onay penceresi; `true` dönerse kullanıcı onayladı.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(d, false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(d, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok == true;
}
