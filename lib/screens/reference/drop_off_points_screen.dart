import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/reference_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/fade_slide_in.dart';
import 'drop_off_point_form_screen.dart';

/// Teslim noktaları (S-19). Moderatör/yönetici ekler ve düzenler;
/// diğer roller yalnızca aktif noktaları görür.
class DropOffPointsScreen extends StatefulWidget {
  const DropOffPointsScreen({super.key});

  @override
  State<DropOffPointsScreen> createState() => _DropOffPointsScreenState();
}

class _DropOffPointsScreenState extends State<DropOffPointsScreen> {
  String? _districtId; // null = tüm ilçeler

  bool _canManage(UserRole? r) =>
      r == UserRole.admin || r == UserRole.moderator;

  void _openForm(DropOffPoint? existing) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DropOffPointFormScreen(existing: existing),
    ),
  );

  void _showDetail(DropOffPoint p, String districtName) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            0,
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconBadge(
                    _typeIcon(p.type),
                    tone: _typeTone(p.type),
                    size: 56,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          style: Theme.of(sheet).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            _TypeTag(p.type),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                districtName,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Theme.of(
                                    sheet,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _Line(Icons.place_outlined, 'Adres', p.address),
              if (p.workingHours != null)
                _Line(Icons.schedule, 'Çalışma saati', p.workingHours!),
              if (p.phone != null)
                _Line(Icons.phone_outlined, 'Telefon', p.phone!),
              const SizedBox(height: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: p.address));
                  Navigator.of(sheet).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Adres kopyalandı')),
                  );
                },
                icon: const Icon(Icons.copy_outlined),
                label: const Text('Adresi kopyala'),
              ),
              TextButton(
                onPressed: () => Navigator.of(sheet).pop(),
                child: const Text('Kapat'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ref = context.watch<ReferenceProvider>();
    final role = context.watch<AuthProvider>().profile?.role;
    final manage = _canManage(role);

    final points = [
      for (final p in ref.dropOffPoints)
        if ((manage || p.isActive) &&
            (_districtId == null || p.districtId == _districtId))
          p,
    ];

    Widget body;
    if (ref.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (ref.error != null && ref.dropOffPoints.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ErrorBanner(message: ref.error!),
            const SizedBox(height: AppSpacing.fieldGap),
            OutlinedButton(
              onPressed: ref.restart,
              child: const Text('Yeniden dene'),
            ),
          ],
        ),
      );
    } else if (points.isEmpty) {
      body = EmptyState(
        icon: Icons.place_outlined,
        title: 'Henüz teslim noktası eklenmedi.',
        actionLabel: manage ? 'Nokta ekle' : null,
        onAction: manage ? () => _openForm(null) : null,
      );
    } else {
      body = ListView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.fieldGap,
          4,
          AppSpacing.fieldGap,
          96,
        ),
        itemCount: points.length,
        itemBuilder: (_, i) {
          final p = points[i];
          final dName = ref.districtName(p.districtId);
          return FadeSlideIn.staggered(
            i,
            key: ValueKey(p.id),
            child: _PointCard(
              point: p,
              districtName: dName,
              manage: manage,
              onTap: () => _showDetail(p, dName),
              onEdit: () => _openForm(p),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Teslim noktaları')),
      floatingActionButton: manage
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(null),
              icon: const Icon(Icons.add),
              label: const Text('Ekle'),
            )
          : null,
      body: Column(
        children: [
          FadeSlideIn.staggered(
            0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.fieldGap,
                4,
                AppSpacing.fieldGap,
                0,
              ),
              child: _Banner(count: ref.loading ? null : points.length),
            ),
          ),
          _DistrictChips(
            selected: _districtId,
            districts: ref.activeDistricts,
            onSelected: (v) => setState(() => _districtId = v),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

IconData _typeIcon(DropOffType t) => switch (t) {
  DropOffType.municipality => Icons.account_balance,
  DropOffType.police => Icons.local_police_outlined,
  DropOffType.transport => Icons.directions_bus_outlined,
  DropOffType.other => Icons.place_outlined,
};

ActionTone _typeTone(DropOffType t) => switch (t) {
  DropOffType.municipality => ActionTone.primary,
  DropOffType.police => ActionTone.accent,
  DropOffType.transport => ActionTone.primary,
  DropOffType.other => ActionTone.neutral,
};

/// Tür etiketi: tür tonunda dolu küçük hap (metin + renk).
class _TypeTag extends StatelessWidget {
  const _TypeTag(this.type);

  final DropOffType type;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = toneColors(Theme.of(context).colorScheme, _typeTone(type));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
      ),
      child: Text(
        type.label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Gradyanlı tanıtım şeridi.
class _Banner extends StatelessWidget {
  const _Banner({required this.count});

  final int? count;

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
          shape: BoxShape.circle,
          color: on.withValues(alpha: alpha),
        ),
      ),
    );
    final sub = count == null || count == 0
        ? 'Resmi kurumlarda güvenli teslim'
        : '$count nokta · resmi kurumlarda güvenli teslim';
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
            color: s.primary.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(right: -30, top: -30, child: circle(120, 0.10)),
          Positioned(right: 50, bottom: -40, child: circle(90, 0.07)),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: on.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.verified_user_outlined, color: on),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Eşyanı güvenle teslim et',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: on,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: on.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Yatay kaydırılan ilçe çipleri ("Tüm ilçeler" + aktif ilçeler).
class _DistrictChips extends StatelessWidget {
  const _DistrictChips({
    required this.selected,
    required this.districts,
    required this.onSelected,
  });

  final String? selected;
  final List<District> districts;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, String? id) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected == id,
        showCheckmark: false,
        onSelected: (_) => onSelected(id),
      ),
    );
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.fieldGap,
          vertical: 8,
        ),
        children: [
          chip('Tüm ilçeler', null),
          for (final d in districts) chip(d.name, d.id),
        ],
      ),
    );
  }
}

class _PointCard extends StatelessWidget {
  const _PointCard({
    required this.point,
    required this.districtName,
    required this.manage,
    required this.onTap,
    required this.onEdit,
  });

  final DropOffPoint point;
  final String districtName;
  final bool manage;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final p = point;
    final tone = _typeTone(p.type);
    final (_, accent) = toneColors(s, tone);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.listGap),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(child: Container(width: 5, color: accent)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconBadge(_typeIcon(p.type), tone: tone, size: 48),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  _TypeTag(p.type),
                                  Text(
                                    districtName,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: s.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.place_outlined,
                                    size: 14,
                                    color: s.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 2),
                                  Expanded(
                                    child: Text(
                                      p.address,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (manage)
                          Column(
                            children: [
                              if (!p.isActive) const Chip(label: Text('Pasif')),
                              IconButton(
                                tooltip: 'Düzenle',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: onEdit,
                              ),
                            ],
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.only(top: 12, left: 4),
                            child: Icon(Icons.chevron_right, color: s.outline),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.label, this.text);

  final IconData icon;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(text, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
