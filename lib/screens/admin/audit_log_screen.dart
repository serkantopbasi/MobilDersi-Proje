import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/audit_log.dart';
import '../../providers/audit_log_provider.dart';
import '../../repositories/admin_user_repository.dart';
import '../../repositories/audit_log_repository.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/item_card.dart' show formatDate;
import '../../widgets/review_card.dart';
import '../../widgets/role_guard.dart';
import '../messages/chat_style.dart' show clockOf;

/// İşlem günlüğü (admin ve moderatör, salt okunur) — docs/modules/admin.md §4.
class AuditLogScreen extends StatelessWidget {
  const AuditLogScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('İşlem günlüğü')),
    body: RoleGuard(
      allowed: const {UserRole.admin, UserRole.moderator},
      child: ChangeNotifierProvider(
        create: (c) => AuditLogProvider(
          c.read<AuditLogRepository>(),
          c.read<AdminUserRepository>(),
        ),
        child: const _Body(),
      ),
    ),
  );
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final log = context.watch<AuditLogProvider>();
    final visible = log.visible;

    Widget chips(List<(String, bool, VoidCallback)> items) =>
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final (label, selected, onTap) in items)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => onTap(),
                  ),
                ),
            ],
          ),
        );

    // Küçük ekranda süzgeçler listeyle birlikte kayabilsin diye tek kaydırma.
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
        child: NestedScrollView(
          headerSliverBuilder: (_, _) => [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: TextField(
                      onChanged: log.search,
                      decoration: const InputDecoration(
                        hintText: 'Kişi veya kayıt adı ara',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  chips([
                    ('Tümü', log.action == null, () => log.setAction(null)),
                    for (final MapEntry(:key, :value)
                        in AuditLog.actions.entries)
                      (value, log.action == key, () => log.setAction(key)),
                  ]),
                  chips([
                    for (final p in LogPeriod.values)
                      (p.label, log.period == p, () => log.setPeriod(p)),
                  ]),
                ],
              ),
            ),
          ],
          body: StateListBody(
            loading: log.loading,
            error: log.error,
            onRetry: log.retry,
            isEmpty: visible.isEmpty,
            emptyIcon: Icons.history,
            emptyTitle: 'Eşleşen kayıt yok.',
            children: [
              for (final (i, l) in visible.indexed)
                FadeSlideIn.staggered(
                  i,
                  key: ValueKey(l.id),
                  child: _LogCard(entry: l),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogCard extends StatelessWidget {
  const _LogCard({required this.entry});

  final AuditLog entry;

  @override
  Widget build(BuildContext context) {
    final log = context.read<AuditLogProvider>();
    final at = entry.createdAt;
    return ReviewCard(
      icon: switch (entry.action) {
        'user.block' => Icons.block,
        'user.unblock' => Icons.lock_open_outlined,
        'settings.update' => Icons.settings_outlined,
        'role.update' => Icons.admin_panel_settings_outlined,
        final a when a.startsWith('user.') => Icons.badge_outlined,
        final a when a.startsWith('item.') => Icons.list_alt_outlined,
        final a when a.startsWith('report.') => Icons.flag_outlined,
        final a when a.startsWith('claim.') => Icons.assignment_outlined,
        final a when a.startsWith('match.') => Icons.link,
        final a when a.startsWith('handover.') => Icons.handshake_outlined,
        final a when a.startsWith('drop_off_point.') => Icons.place_outlined,
        _ => Icons.tune,
      },
      tone: entry.action == 'user.block'
          ? ActionTone.accent
          : ActionTone.primary,
      title: entry.label,
      subtitle: at == null
          ? 'Kaydediliyor…'
          : '${formatDate(at)} ${clockOf(at)}',
      children: [
        if (entry.action.startsWith('user.'))
          InfoRow(Icons.person_outline, 'Hesap: ${log.nameOf(entry.targetId)}'),
        if (entry.title != null)
          InfoRow(Icons.description_outlined, 'Kayıt: ${entry.title}'),
        if (entry.note != null)
          InfoRow(Icons.notes_outlined, 'Gerekçe: ${entry.note}'),
        if (entry.change != null) InfoRow(Icons.swap_horiz, entry.change!),
        InfoRow(
          Icons.admin_panel_settings_outlined,
          'Yapan: ${log.nameOf(entry.actorId)}',
        ),
      ],
    );
  }
}
