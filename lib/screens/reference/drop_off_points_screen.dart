import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/reference_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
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
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          0,
          AppSpacing.screenPadding,
          AppSpacing.screenPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('${p.type.label} · $districtName'),
            const SizedBox(height: 12),
            _Line(Icons.place_outlined, p.address),
            if (p.workingHours != null) _Line(Icons.schedule, p.workingHours!),
            if (p.phone != null) _Line(Icons.phone_outlined, p.phone!),
          ],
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
        padding: const EdgeInsets.all(AppSpacing.fieldGap),
        itemCount: points.length,
        itemBuilder: (_, i) {
          final p = points[i];
          final dName = ref.districtName(p.districtId);
          return Card(
            child: ListTile(
              title: Text(p.name),
              subtitle: Text(
                '${p.type.label} · $dName\n${p.address}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: true,
              onTap: () => _showDetail(p, dName),
              trailing: manage
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!p.isActive) const Chip(label: Text('Pasif')),
                        IconButton(
                          tooltip: 'Düzenle',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openForm(p),
                        ),
                      ],
                    )
                  : null,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.fieldGap,
              8,
              AppSpacing.fieldGap,
              0,
            ),
            child: DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _districtId,
              decoration: const InputDecoration(labelText: 'İlçe'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Tüm ilçeler')),
                for (final d in ref.activeDistricts)
                  DropdownMenuItem(value: d.id, child: Text(d.name)),
              ],
              onChanged: (v) => setState(() => _districtId = v),
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
