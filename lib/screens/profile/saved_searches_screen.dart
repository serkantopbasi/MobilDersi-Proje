import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/item.dart';
import '../../models/saved_search.dart';
import '../../providers/reference_provider.dart';
import '../../providers/saved_search_provider.dart';
import '../../widgets/error_banner.dart';

/// Kayıtlı aramalar (docs/modules/saved-search.md).
class SavedSearchesScreen extends StatefulWidget {
  const SavedSearchesScreen({super.key});

  @override
  State<SavedSearchesScreen> createState() => _SavedSearchesScreenState();
}

class _SavedSearchesScreenState extends State<SavedSearchesScreen> {
  ItemType _type = ItemType.found;
  String? _categoryId;
  String? _districtId;

  Future<void> _run(Future<String?> Function() op) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await op();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _add() {
    final ref = context.read<ReferenceProvider>();
    final category = ref.categories
        .where((c) => c.id == _categoryId)
        .firstOrNull;
    final district = ref.districts
        .where((d) => d.id == _districtId)
        .firstOrNull;
    return _run(
      () => context.read<SavedSearchProvider>().add(
        SavedSearch(
          type: _type,
          categoryId: category?.id,
          categoryName: category?.name,
          districtId: district?.id,
          districtName: district?.name,
          createdAt: DateTime.now(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<SavedSearchProvider>();
    final ref = context.watch<ReferenceProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Kayıtlı aramalar')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              const Text(
                'Aramanıza uyan yeni bir ilan yayınlanınca Bildirimler '
                'ekranında görürsünüz.',
              ),
              const SizedBox(height: AppSpacing.fieldGap),
              SegmentedButton<ItemType>(
                segments: const [
                  ButtonSegment(value: ItemType.found, label: Text('Bulunan')),
                  ButtonSegment(value: ItemType.lost, label: Text('Kayıp')),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              const SizedBox(height: AppSpacing.fieldGap),
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Tüm kategoriler'),
                  ),
                  for (final c in ref.categories.where((c) => c.isActive))
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              const SizedBox(height: AppSpacing.fieldGap),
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
                onChanged: (v) => setState(() => _districtId = v),
              ),
              const SizedBox(height: AppSpacing.toButton),
              FilledButton(
                onPressed: saved.busy ? null : _add,
                child: const Text('Aramayı kaydet'),
              ),
              if (saved.error != null) ...[
                const SizedBox(height: AppSpacing.toBanner),
                ErrorBanner(message: saved.error!),
              ],
              const SizedBox(height: AppSpacing.sectionGap),
              for (final s in saved.entries)
                Card(
                  child: ListTile(
                    title: Text(s.label),
                    trailing: IconButton(
                      tooltip: 'Aramayı sil',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: saved.busy
                          ? null
                          : () => _run(() => saved.remove(s)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
