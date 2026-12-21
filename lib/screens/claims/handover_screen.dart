import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/claim_models.dart';
import '../../models/reference_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/claims_provider.dart';
import '../../providers/live_share_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/item_card.dart';
import '../../widgets/live_location_card.dart';

/// Teslim planı (S-16): yöntem, teslim noktası, zaman ve iki taraf onayı.
class HandoverScreen extends StatefulWidget {
  const HandoverScreen({super.key, required this.handoverId});

  final String handoverId;

  @override
  State<HandoverScreen> createState() => _HandoverScreenState();
}

class _HandoverScreenState extends State<HandoverScreen>
    with WidgetsBindingObserver {
  late LiveShareProvider _live;
  HandoverMethod _method = HandoverMethod.dropOff;
  String? _pointId;
  String? _districtId;
  DateTime? _when;
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _live = context.read<LiveShareProvider>();
  }

  /// Canlı paylaşım yalnız ön planda çalışır: arka plana gidince durur.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _live.stopSharing();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _live.unbind();
    super.dispose();
  }

  /// Kayıtlı plan varsa formu bir kez ondan doldurur.
  void _seed(Handover h) {
    if (_seeded) return;
    _seeded = true;
    _method = h.method ?? HandoverMethod.dropOff;
    _pointId = h.dropOffPointId;
    _when = h.scheduledAt;
  }

  Future<void> _pickWhen() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _when ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _when ?? now.add(const Duration(hours: 1)),
      ),
    );
    if (time == null || !mounted) return;
    setState(
      () => _when = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _save(Handover h, List<DropOffPoint> points) async {
    final claims = context.read<ClaimsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    DropOffPoint? point;
    for (final p in points) {
      if (p.id == _pointId) point = p;
    }
    final ok = await claims.savePlan(
      h,
      method: _method,
      point: point,
      when: _when,
    );
    if (ok) {
      messenger.showSnackBar(const SnackBar(content: Text('Plan kaydedildi.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final claims = context.watch<ClaimsProvider>();
    final h = claims.handoverById(widget.handoverId);
    if (h == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Teslim planı')),
        body: claims.loading
            ? const Center(child: CircularProgressIndicator())
            : const EmptyState(
                icon: Icons.search_off,
                title: 'Teslim kaydı bulunamadı.',
              ),
      );
    }
    _seed(h);
    final uid = context.watch<AuthProvider>().profile?.uid ?? '';
    final ref = context.watch<ReferenceProvider>();
    final theme = Theme.of(context);
    final isParticipant = h.isParticipant(uid);
    final editable =
        isParticipant &&
        (h.status == HandoverStatus.planning ||
            h.status == HandoverStatus.scheduled);
    final points = [
      for (final p in ref.dropOffPoints)
        if (p.isActive || p.id == h.dropOffPointId) p,
    ];
    final visiblePoints = [
      for (final p in points)
        if (_districtId == null ||
            p.districtId == _districtId ||
            p.id == _pointId)
          p,
    ];
    final busy = claims.busy;
    if (isParticipant) {
      final peerUid = uid == h.finderId ? h.ownerId : h.finderId;
      // bind aynı kimlikle tekrar çağrılırsa bir şey yapmaz.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _live.bind(h.id, uid, peerUid);
      });
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Teslim planı')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              Text(h.itemTitle, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              HandoverStatusChip(h.status),
              const SizedBox(height: AppSpacing.fieldGap),
              _StepStrip(status: h.status),
              if (claims.error != null) ...[
                const SizedBox(height: AppSpacing.fieldGap),
                ErrorBanner(message: claims.error!),
              ],
              const SizedBox(height: AppSpacing.fieldGap),
              if (editable) ...[
                SegmentedButton<HandoverMethod>(
                  segments: [
                    for (final m in HandoverMethod.values)
                      ButtonSegment(
                        value: m,
                        label: Text(m.label, textAlign: TextAlign.center),
                      ),
                  ],
                  selected: {_method},
                  onSelectionChanged: busy
                      ? null
                      : (s) => setState(() => _method = s.first),
                ),
                const SizedBox(height: AppSpacing.fieldGap),
                if (_method == HandoverMethod.dropOff) ...[
                  DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _districtId,
                    decoration: const InputDecoration(labelText: 'İlçe'),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Tüm ilçeler'),
                      ),
                      for (final d in ref.districts.where((d) => d.isActive))
                        DropdownMenuItem(value: d.id, child: Text(d.name)),
                    ],
                    onChanged: busy
                        ? null
                        : (v) => setState(() => _districtId = v),
                  ),
                  const SizedBox(height: AppSpacing.fieldGap),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: visiblePoints.any((p) => p.id == _pointId)
                        ? _pointId
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Teslim noktası',
                    ),
                    items: [
                      for (final p in visiblePoints)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text(p.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: busy
                        ? null
                        : (v) => setState(() => _pointId = v),
                  ),
                  if (visiblePoints.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Seçilebilir teslim noktası yok.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                ] else
                  const Text('Doğrudan buluşma moderatör onayı gerektirir.'),
                const SizedBox(height: AppSpacing.fieldGap),
                OutlinedButton.icon(
                  onPressed: busy ? null : _pickWhen,
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    _when == null
                        ? 'Tarih ve saat seç'
                        : '${formatDate(_when!)} ${_two(_when!.hour)}:${_two(_when!.minute)}',
                  ),
                ),
                const SizedBox(height: AppSpacing.toButton),
                FilledButton(
                  onPressed: busy ? null : () => _save(h, points),
                  child: const Text('Planı kaydet'),
                ),
              ] else
                _PlanSummary(h: h),
              if (isParticipant && h.status == HandoverStatus.scheduled) ...[
                const SizedBox(height: AppSpacing.fieldGap),
                LiveLocationCard(handover: h),
              ],
              const Divider(height: 32),
              Text('Teslim onayları', style: theme.textTheme.titleMedium),
              if (h.status == HandoverStatus.planning)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Onay için önce planı kaydedin.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              _ConfirmTile(
                label: 'Bulan: eşyayı teslim ettim',
                value: h.finderConfirmed,
                enabled:
                    !busy &&
                    uid == h.finderId &&
                    h.status == HandoverStatus.scheduled &&
                    !h.finderConfirmed,
                onChanged: () => context.read<ClaimsProvider>().confirmMine(h),
              ),
              _ConfirmTile(
                label: 'Sahibi: eşyayı teslim aldım',
                value: h.ownerConfirmed,
                enabled:
                    !busy &&
                    uid == h.ownerId &&
                    h.status == HandoverStatus.scheduled &&
                    !h.ownerConfirmed,
                onChanged: () => context.read<ClaimsProvider>().confirmMine(h),
              ),
              if (h.method == HandoverMethod.direct &&
                  h.status != HandoverStatus.cancelled)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    h.directApproved
                        ? Icons.verified_outlined
                        : Icons.hourglass_empty,
                  ),
                  title: Text(
                    h.directApproved
                        ? 'Buluşma moderatörce onaylandı'
                        : 'Buluşma moderatör onayı bekliyor',
                  ),
                ),
              if (h.status == HandoverStatus.completed)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('Teslim tamamlandı.'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

class _PlanSummary extends StatelessWidget {
  const _PlanSummary({required this.h});

  final Handover h;

  @override
  Widget build(BuildContext context) {
    if (h.method == null) {
      return const Text('Henüz plan yapılmadı.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Yöntem: ${h.method!.label}'),
        if (h.dropOffPointName != null)
          Text('Teslim noktası: ${h.dropOffPointName}'),
        if (h.scheduledAt != null)
          Text(
            'Zaman: ${formatDate(h.scheduledAt!)} ${_two(h.scheduledAt!.hour)}:${_two(h.scheduledAt!.minute)}',
          ),
      ],
    );
  }
}

class _ConfirmTile extends StatelessWidget {
  const _ConfirmTile({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(value ? 'Onaylandı' : 'Onaylanmadı'),
    value: value,
    onChanged: enabled ? (_) => onChanged() : null,
  );
}

/// Planlanıyor → Planlandı → Tamamlandı şeridi (iptal ayrı rozetle gösterilir).
class _StepStrip extends StatelessWidget {
  const _StepStrip({required this.status});

  final HandoverStatus status;

  @override
  Widget build(BuildContext context) {
    final steps = [
      HandoverStatus.planning,
      HandoverStatus.scheduled,
      HandoverStatus.completed,
    ];
    final current = steps.indexOf(status);
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                Icon(
                  i <= current
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: i <= current ? scheme.primary : scheme.outline,
                ),
                Text(
                  steps[i].label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
