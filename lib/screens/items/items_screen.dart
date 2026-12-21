import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/geo.dart';
import '../../models/item.dart';
import '../../providers/items_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/fade_slide_in.dart';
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

  /// "Yakınlık" sıralaması: yalnız cihazda, konum istenince (docs/prompts/location.md §8.3).
  bool _nearby = false;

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
        color: focused ? s.primary : Colors.transparent,
        width: focused ? 2 : 1,
      ),
    );
  }

  Future<void> _toggleNearby(bool on) async {
    if (!on) {
      setState(() => _nearby = false);
      return;
    }
    final loc = context.read<LocationProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await loc.locate();
    if (!mounted) return;
    if (ok) {
      setState(() => _nearby = true);
    } else {
      setState(() => _nearby = false);
      messenger.showSnackBar(
        SnackBar(content: Text(loc.failureMessage ?? 'Konum alınamadı.')),
      );
    }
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
    var list = items.filtered(type);
    final loc = context.watch<LocationProvider>();
    final origin = _nearby ? loc.lastFix?.pos : null;
    if (origin != null) list = sortByDistance(list, origin);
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
      itemBuilder: (_, i) => FadeSlideIn.staggered(
        i,
        key: ValueKey(list[i].id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (origin != null && list[i].location != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text(
                  '${formatDistance(distanceMeters(origin, list[i].location!))} uzaklıkta',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ItemCard(
              item: list[i],
              categoryIconKey: ref.categoryIconKey(list[i].categoryId),
              onTap: () => _open(list[i]),
            ),
          ],
        ),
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
          title: Text(
            'İlanlar',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(68),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.fieldGap,
                0,
                AppSpacing.fieldGap,
                8,
              ),
              child: _PillTabs(lost: lost, found: found),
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
                        filled: true,
                        fillColor: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerLowest,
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
                    child:
                        (filterCount > 0
                        ? IconButton.filled
                        : IconButton.filledTonal)(
                          tooltip: 'Filtre',
                          icon: const Icon(Icons.tune),
                          onPressed: _openFilters,
                        ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.fieldGap, 4, AppSpacing.fieldGap, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilterChip(
                  avatar: context.watch<LocationProvider>().locating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.near_me_outlined, size: 18),
                  label: const Text('Yakınlık'),
                  selected: _nearby,
                  onSelected: context.watch<LocationProvider>().locating
                      ? null
                      : _toggleNearby,
                ),
              ),
            ),
            if (filterCount > 0) _FilterChips(onEdit: _openFilters),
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

/// Hap biçimli sekme çubuğu: seçili sekmede dolu gösterge; Kayıp turuncu,
/// Bulunan teal, kaydırırken renk akıcı geçer. Şartname: `items-redesign.md`.
class _PillTabs extends StatelessWidget {
  const _PillTabs({required this.lost, required this.found});

  final int lost;
  final int found;

  static Widget _tab(IconData icon, String text) => Tab(
    height: 48,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 6),
        Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(text)),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final c = DefaultTabController.of(context);
    Color dark(Color x) =>
        Color.alphaBlend(Colors.black.withValues(alpha: 0.22), x);
    return AnimatedBuilder(
      animation: c.animation!,
      builder: (context, _) {
        final color = Color.lerp(
          dark(s.tertiary),
          dark(s.primary),
          c.animation!.value.clamp(0.0, 1.0),
        )!;
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: s.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(28),
          ),
          child: TabBar(
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.tab,
            splashBorderRadius: BorderRadius.circular(24),
            labelColor: Colors.white,
            unselectedLabelColor: s.onSurfaceVariant,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            indicator: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            tabs: [
              _tab(Icons.search_off, 'Kayıp ($lost)'),
              _tab(Icons.inventory_2_outlined, 'Bulunan ($found)'),
            ],
          ),
        );
      },
    );
  }
}

/// Etkin filtreleri silinebilir çip olarak gösterir.
class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final ref = context.watch<ReferenceProvider>();
    String districtName(String id) {
      for (final d in ref.districts) {
        if (d.id == id) return d.name;
      }
      return '—';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.fieldGap,
        8,
        AppSpacing.fieldGap,
        0,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (items.categoryId != null)
              InputChip(
                avatar: const Icon(Icons.category_outlined, size: 16),
                label: Text('Kategori: ${ref.categoryName(items.categoryId!)}'),
                onPressed: onEdit,
                onDeleted: () => items.setFilters(district: items.districtId),
                deleteButtonTooltipMessage: 'Kategori filtresini kaldır',
              ),
            if (items.districtId != null)
              InputChip(
                avatar: const Icon(Icons.place_outlined, size: 16),
                label: Text('İlçe: ${districtName(items.districtId!)}'),
                onPressed: onEdit,
                onDeleted: () => items.setFilters(category: items.categoryId),
                deleteButtonTooltipMessage: 'İlçe filtresini kaldır',
              ),
            TextButton(
              onPressed: items.clearFilters,
              child: const Text('Temizle'),
            ),
          ],
        ),
      ),
    );
  }
}
