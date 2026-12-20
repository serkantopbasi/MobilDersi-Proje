import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/item.dart';
import '../../providers/items_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/item_card.dart';
import 'item_detail_screen.dart';

/// İlanlar (S-06): Kayıp/Bulunan sekmeleri, arama ve filtre.
class ItemsScreen extends StatefulWidget {
  const ItemsScreen({super.key});

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: context.read<ItemsProvider>().query);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openFilters() {
    final items = context.read<ItemsProvider>();
    final ref = context.read<ReferenceProvider>();
    String? cat = items.categoryId;
    String? dist = items.districtId;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            0,
            AppSpacing.screenPadding,
            AppSpacing.screenPadding + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: cat,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Tüm kategoriler'),
                  ),
                  for (final c in ref.activeCategories)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (v) => setSheet(() => cat = v),
              ),
              const SizedBox(height: AppSpacing.fieldGap),
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: dist,
                decoration: const InputDecoration(labelText: 'İlçe'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Tüm ilçeler'),
                  ),
                  for (final d in ref.activeDistricts)
                    DropdownMenuItem(value: d.id, child: Text(d.name)),
                ],
                onChanged: (v) => setSheet(() => dist = v),
              ),
              const SizedBox(height: AppSpacing.toButton),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        items.setFilters();
                        Navigator.pop(sheetContext);
                      },
                      child: const Text('Temizle'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        items.setFilters(category: cat, district: dist);
                        Navigator.pop(sheetContext);
                      },
                      child: const Text('Uygula'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _pill(BuildContext context, {bool focused = false}) {
    final s = Theme.of(context).colorScheme;
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: BorderSide(
        color: focused ? s.primary : s.outlineVariant,
        width: focused ? 2 : 1,
      ),
    );
  }

  void _open(Item i) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => ItemDetailScreen(itemId: i.id)),
  );

  Widget _list(ItemType type) {
    final items = context.watch<ItemsProvider>();
    final ref = context.watch<ReferenceProvider>();
    if (items.loading) return const Center(child: CircularProgressIndicator());
    if (items.error != null && items.activeItems.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ErrorBanner(message: items.error!),
            const SizedBox(height: AppSpacing.fieldGap),
            OutlinedButton(
              onPressed: items.restart,
              child: const Text('Yeniden dene'),
            ),
          ],
        ),
      );
    }
    final list = items.filtered(type);
    if (list.isEmpty) {
      final filtered =
          items.query.trim().isNotEmpty || items.activeFilterCount > 0;
      return EmptyState(
        icon: Icons.search_off,
        title: filtered ? 'Bu filtreyle ilan bulunamadı.' : 'Henüz ilan yok.',
        actionLabel: filtered ? 'Filtreleri temizle' : null,
        onAction: filtered
            ? () {
                _search.clear();
                items.clearFilters();
              }
            : null,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.fieldGap),
      itemCount: list.length,
      itemBuilder: (_, i) => ItemCard(
        item: list[i],
        categoryIconKey: ref.categoryIconKey(list[i].categoryId),
        onTap: () => _open(list[i]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final lost = items.loading ? 0 : items.filtered(ItemType.lost).length;
    final found = items.loading ? 0 : items.filtered(ItemType.found).length;
    final filterCount = items.activeFilterCount;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('İlanlar'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(52),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.fieldGap,
                0,
                AppSpacing.fieldGap,
                4,
              ),
              child: TabBar(
                tabs: [
                  Tab(text: 'Kayıp ($lost)'),
                  Tab(text: 'Bulunan ($found)'),
                ],
              ),
            ),
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.fieldGap,
                12,
                AppSpacing.fieldGap,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        labelText: 'Ara',
                        border: _pill(context),
                        enabledBorder: _pill(context),
                        focusedBorder: _pill(context, focused: true),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Aramayı temizle',
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _search.clear();
                                  items.setQuery('');
                                },
                              ),
                      ),
                      onChanged: items.setQuery,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Badge(
                    isLabelVisible: filterCount > 0,
                    label: Text('$filterCount'),
                    child: IconButton.filledTonal(
                      tooltip: 'Filtre',
                      icon: const Icon(Icons.tune),
                      onPressed: _openFilters,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [_list(ItemType.lost), _list(ItemType.found)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
