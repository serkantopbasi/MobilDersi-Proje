import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/category_icons.dart';
import '../../core/reference_validators.dart';
import '../../core/validators.dart';
import '../../models/app_user.dart';
import '../../models/reference_models.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/role_guard.dart';

/// Tanım yönetimi (S-26): kategori, ilçe, mahalle. Yalnızca yönetici.
/// Silme yoktur; kayıtlar pasifleştirilir (docs/03 A-6).
class ReferenceManagementScreen extends StatelessWidget {
  const ReferenceManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowed: const {UserRole.admin},
      fallback: Scaffold(
        appBar: AppBar(title: const Text('Tanımlar')),
        body: const EmptyState(
          icon: Icons.lock_outline,
          title: 'Bu sayfaya erişim izniniz yok.',
        ),
      ),
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Tanımlar'),
            actions: [
              PopupMenuButton<String>(
                tooltip: 'Diğer işlemler',
                onSelected: (_) => _seed(context),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'seed',
                    child: Text('Varsayılan verileri yükle'),
                  ),
                ],
              ),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Kategoriler'),
                Tab(text: 'İlçeler'),
                Tab(text: 'Mahalleler'),
              ],
            ),
          ),
          body: const TabBarView(
            children: [_CategoriesTab(), _DistrictsTab(), _NeighborhoodsTab()],
          ),
        ),
      ),
    );
  }

  Future<void> _seed(BuildContext context) async {
    final ref = context.read<ReferenceProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Varsayılan verileri yükle'),
        content: const Text(
          '9 kategori ve Malatya\'nın 13 ilçesi eklenecek; var olanlar değişmez.\n\n'
          'İlçe listesini resmî kaynakla doğruladınız mı?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Yükle'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final n = await ref.seedDefaults();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          n == null
              ? (ref.error ?? 'Yükleme başarısız.')
              : n == 0
              ? 'Zaten yüklü.'
              : '$n kayıt eklendi.',
        ),
      ),
    );
  }
}

void _toast(BuildContext context, ReferenceProvider ref) {
  if (ref.error != null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(ref.error!)));
  }
}

// -------------------------------------------------------------------- Sekmeler

class _CategoriesTab extends StatelessWidget {
  const _CategoriesTab();

  @override
  Widget build(BuildContext context) {
    final ref = context.watch<ReferenceProvider>();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const _EditDialog.category(),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Ekle'),
      ),
      body: ref.loading
          ? const Center(child: CircularProgressIndicator())
          : ref.categories.isEmpty
          ? const EmptyState(
              icon: Icons.category_outlined,
              title: 'Henüz kategori yok.',
              message: 'Sağ üstteki menüden varsayılanları yükleyebilirsiniz.',
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                for (final c in ref.categories)
                  ListTile(
                    leading: Icon(categoryIcon(c.icon)),
                    title: Text(c.name),
                    subtitle: Text('Sıra: ${c.order}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: c.isActive,
                          onChanged: (v) async {
                            final ok = await ref.saveCategory(
                              c.copyWith(isActive: v),
                            );
                            if (!ok && context.mounted) _toast(context, ref);
                          },
                        ),
                        IconButton(
                          tooltip: 'Düzenle',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) => _EditDialog.category(existing: c),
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

class _DistrictsTab extends StatelessWidget {
  const _DistrictsTab();

  @override
  Widget build(BuildContext context) {
    final ref = context.watch<ReferenceProvider>();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const _EditDialog.district(),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Ekle'),
      ),
      body: ref.loading
          ? const Center(child: CircularProgressIndicator())
          : ref.districts.isEmpty
          ? const EmptyState(
              icon: Icons.map_outlined,
              title: 'Henüz ilçe yok.',
              message: 'Sağ üstteki menüden varsayılanları yükleyebilirsiniz.',
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                for (final d in ref.districts)
                  ListTile(
                    title: Text(d.name),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: d.isActive,
                          onChanged: (v) async {
                            final ok = await ref.saveDistrict(
                              d.copyWith(isActive: v),
                            );
                            if (!ok && context.mounted) _toast(context, ref);
                          },
                        ),
                        IconButton(
                          tooltip: 'Düzenle',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) => _EditDialog.district(existing: d),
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

class _NeighborhoodsTab extends StatefulWidget {
  const _NeighborhoodsTab();

  @override
  State<_NeighborhoodsTab> createState() => _NeighborhoodsTabState();
}

class _NeighborhoodsTabState extends State<_NeighborhoodsTab> {
  String? _districtId;

  @override
  Widget build(BuildContext context) {
    final ref = context.watch<ReferenceProvider>();
    final list = [
      for (final n in ref.neighborhoods)
        if (_districtId == null || n.districtId == _districtId) n,
    ];
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => _EditDialog.neighborhood(districtId: _districtId),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Ekle'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.fieldGap),
            child: DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _districtId,
              decoration: const InputDecoration(labelText: 'İlçe'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Tüm ilçeler')),
                for (final d in ref.districts)
                  DropdownMenuItem(value: d.id, child: Text(d.name)),
              ],
              onChanged: (v) => setState(() => _districtId = v),
            ),
          ),
          Expanded(
            child: ref.loading
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                ? const EmptyState(
                    icon: Icons.holiday_village_outlined,
                    title: 'Henüz mahalle yok.',
                    message: 'Mahalleleri ilçe seçerek siz eklersiniz.',
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 88),
                    children: [
                      for (final n in list)
                        ListTile(
                          title: Text(n.name),
                          subtitle: Text(ref.districtName(n.districtId)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
                                value: n.isActive,
                                onChanged: (v) async {
                                  final ok = await ref.saveNeighborhood(
                                    n.copyWith(isActive: v),
                                  );
                                  if (!ok && context.mounted)
                                    _toast(context, ref);
                                },
                              ),
                              IconButton(
                                tooltip: 'Düzenle',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => showDialog<void>(
                                  context: context,
                                  builder: (_) =>
                                      _EditDialog.neighborhood(existing: n),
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

// ---------------------------------------------------------------------- Dialog

enum _Kind { category, district, neighborhood }

class _EditDialog extends StatefulWidget {
  const _EditDialog.category({this.existing})
    : _kind = _Kind.category,
      districtId = null;
  const _EditDialog.district({this.existing})
    : _kind = _Kind.district,
      districtId = null;
  const _EditDialog.neighborhood({this.existing, this.districtId})
    : _kind = _Kind.neighborhood;

  final _Kind _kind;

  /// Düzenlenen kayıt (ItemCategory / District / Neighborhood) veya null (yeni).
  final Object? existing;

  /// Yeni mahallede varsayılan ilçe.
  final String? districtId;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _order;
  late String _icon;
  String? _districtId;
  bool _districtError = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(
      text: switch (e) {
        ItemCategory c => c.name,
        District d => d.name,
        Neighborhood n => n.name,
        _ => '',
      },
    );
    _order = TextEditingController(text: e is ItemCategory ? '${e.order}' : '');
    _icon = e is ItemCategory ? e.icon : 'other';
    _districtId = e is Neighborhood ? e.districtId : widget.districtId;
  }

  @override
  void dispose() {
    _name.dispose();
    _order.dispose();
    super.dispose();
  }

  String? _orderError(String? v) {
    final n = int.tryParse((v ?? '').trim());
    return (n == null || n < 0 || n > 999)
        ? '0–999 arası bir sayı girin.'
        : null;
  }

  Future<void> _save() async {
    final ref = context.read<ReferenceProvider>();
    if (ref.busy) return;
    final isNeighborhood = widget._kind == _Kind.neighborhood;
    setState(() => _districtError = isNeighborhood && _districtId == null);
    if (!_formKey.currentState!.validate() || _districtError) return;
    final name = normalizeName(_name.text);
    final e = widget.existing;
    final bool ok;
    switch (widget._kind) {
      case _Kind.category:
        ok = await ref.saveCategory(
          ItemCategory(
            id: e is ItemCategory ? e.id : '',
            name: name,
            icon: _icon,
            order: int.parse(_order.text.trim()),
            isActive: e is ItemCategory ? e.isActive : true,
          ),
        );
      case _Kind.district:
        ok = await ref.saveDistrict(
          District(
            id: e is District ? e.id : '',
            name: name,
            isActive: e is District ? e.isActive : true,
          ),
        );
      case _Kind.neighborhood:
        ok = await ref.saveNeighborhood(
          Neighborhood(
            id: e is Neighborhood ? e.id : '',
            name: name,
            districtId: _districtId!,
            isActive: e is Neighborhood ? e.isActive : true,
          ),
        );
    }
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ref = context.watch<ReferenceProvider>();
    final busy = ref.busy;
    final title = switch (widget._kind) {
      _Kind.category => 'Kategori',
      _Kind.district => 'İlçe',
      _Kind.neighborhood => 'Mahalle',
    };
    return AlertDialog(
      title: Text(widget.existing == null ? '$title ekle' : '$title düzenle'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ref.error != null) ...[
                ErrorBanner(message: ref.error!),
                const SizedBox(height: AppSpacing.toBanner),
              ],
              TextFormField(
                controller: _name,
                enabled: !busy,
                autofocus: true,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                decoration: const InputDecoration(labelText: 'Ad'),
                validator: (v) => validateRefName(
                  v,
                  max: widget._kind == _Kind.neighborhood ? 60 : 40,
                ),
              ),
              if (widget._kind == _Kind.category) ...[
                const SizedBox(height: AppSpacing.fieldGap),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _icon,
                  decoration: const InputDecoration(labelText: 'İkon'),
                  items: [
                    for (final k in categoryIconKeys)
                      DropdownMenuItem(
                        value: k,
                        child: Row(
                          children: [
                            Icon(categoryIcon(k)),
                            const SizedBox(width: 8),
                            Text(k),
                          ],
                        ),
                      ),
                  ],
                  onChanged: busy ? null : (v) => setState(() => _icon = v!),
                ),
                const SizedBox(height: AppSpacing.fieldGap),
                TextFormField(
                  controller: _order,
                  enabled: !busy,
                  keyboardType: TextInputType.number,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: const InputDecoration(labelText: 'Sıra (0–999)'),
                  validator: _orderError,
                ),
              ],
              if (widget._kind == _Kind.neighborhood) ...[
                const SizedBox(height: AppSpacing.fieldGap),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _districtId,
                  decoration: InputDecoration(
                    labelText: 'İlçe',
                    errorText: _districtError ? 'İlçe seçin.' : null,
                  ),
                  items: [
                    for (final d in ref.districts)
                      DropdownMenuItem(value: d.id, child: Text(d.name)),
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          _districtId = v;
                          _districtError = false;
                        }),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy
              ? null
              : () {
                  ref.clearError();
                  Navigator.of(context).pop();
                },
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: busy ? null : _save,
          child: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Kaydet'),
        ),
      ],
    );
  }
}
