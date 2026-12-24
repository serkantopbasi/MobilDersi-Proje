import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/geo.dart';
import '../../core/item_validators.dart';
import '../../core/validators.dart';
import '../../models/item.dart';
import '../../models/item_photo.dart';
import '../../providers/auth_provider.dart';
import '../../providers/items_provider.dart';
import '../../providers/photo_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/item_card.dart';
import '../../widgets/location_field.dart';
import '../../widgets/photos_field.dart';

/// İlan ver / düzenle (S-10). `existing == null` ise İlan Ver sekmesidir
/// (başarıda form temizlenir); doluysa düzenleme sayfasıdır (başarıda kapanır).
class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key, this.existing, this.initialType});

  final Item? existing;

  /// Verilirse form ayrı sayfa olarak açılmıştır: tür önceden seçilir,
  /// başarıda sayfa kapanır (docs/prompts/user-role.md §5).
  final ItemType? initialType;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _note = TextEditingController();
  final _date = TextEditingController();
  final _titleFocus = FocusNode();
  final _descFocus = FocusNode();
  final _noteFocus = FocusNode();

  ItemType _type = ItemType.lost;
  String? _categoryId;
  String? _districtId;
  String? _neighborhoodId;
  late DateTime _eventDate;
  GeoPos? _location;
  late PhotoDraft _photos = _newDraft();
  bool _photosSaving = false;
  bool _dirty = false;
  bool _categoryError = false;
  bool _districtError = false;
  int _formEpoch = 0; // başarıdan sonra açılır listeleri sıfırlamak için
  bool _homeApplied = false; // profildeki ilçe bir kez önerilir

  bool get _editing => widget.existing != null;
  bool get _asPage => widget.initialType != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final now = DateTime.now();
    _eventDate = e?.eventDate ?? DateTime(now.year, now.month, now.day);
    _type = widget.initialType ?? _type;
    if (e != null) {
      _type = e.type;
      _title.text = e.title;
      _desc.text = e.description;
      _note.text = e.currentLocationNote ?? '';
      _location = e.location;
      if (e.photoCount > 0) _loadExistingPhotos(e);
      _categoryId = e.categoryId;
      _districtId = e.districtId;
      _neighborhoodId = e.neighborhoodId;
    }
    _date.text = formatDate(_eventDate);
    for (final c in [_title, _desc, _note]) {
      c.addListener(() {
        if (!_dirty) setState(() => _dirty = true);
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _desc, _note, _date]) {
      c.dispose();
    }
    for (final f in [_titleFocus, _descFocus, _noteFocus]) {
      f.dispose();
    }
    _photos.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate.isAfter(today) ? today : _eventDate,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today,
    );
    if (picked != null) {
      setState(() {
        _eventDate = picked;
        _date.text = formatDate(picked);
        _dirty = true;
      });
    }
  }

  PhotoDraft _newDraft([List<ItemPhoto> existing = const []]) =>
      PhotoDraft(existing)..addListener(() => _dirty = true);

  /// Düzenlemede mevcut fotoğrafları yükler (yüklenemezse boş taslakla devam eder).
  Future<void> _loadExistingPhotos(Item e) async {
    try {
      final list = await context.read<PhotoProvider>().load(e.id, e.photoCount);
      if (!mounted) return;
      setState(() => _photos = _newDraft(list));
    } catch (_) {
      // Fotoğraflar okunamadı: kullanıcı yenilerini ekleyebilir.
    }
  }

  Future<void> _submit() async {
    final items = context.read<ItemsProvider>();
    final ref = context.read<ReferenceProvider>();
    final uid = context.read<AuthProvider>().profile?.uid;
    if (items.busy || uid == null) return;
    setState(() {
      _categoryError = _categoryId == null;
      _districtError = _districtId == null;
    });
    if (!_formKey.currentState!.validate() ||
        _categoryId == null ||
        _districtId == null) {
      if (validateItemTitle(_title.text) != null) {
        _titleFocus.requestFocus();
      } else if (validateItemDescription(_desc.text) != null) {
        _descFocus.requestFocus();
      } else if (_type == ItemType.found &&
          validateLocationNote(_note.text) != null) {
        _noteFocus.requestFocus();
      }
      return;
    }
    final note = normalizeName(_note.text);
    final draft = ItemDraft(
      type: _type,
      title: normalizeName(_title.text),
      description: normalizeName(_desc.text),
      categoryId: _categoryId!,
      categoryName: ref.categoryName(_categoryId!),
      districtId: _districtId!,
      districtName: ref.districtName(_districtId!),
      neighborhoodId: _neighborhoodId,
      eventDate: _eventDate,
      currentLocationNote: _type == ItemType.found && note.isNotEmpty
          ? note
          : null,
      location: _location,
    );
    final photoProvider = context.read<PhotoProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = _editing
        ? await items.update(widget.existing!.id, draft)
        : await items.create(draft, uid);
    if (!ok || !mounted) return;
    // Fotoğraflar ilandan sonra yazılır; başarısızlık ilanı geri almaz.
    var photoFailed = false;
    final itemId = _editing ? widget.existing!.id : items.lastCreatedId;
    if (itemId != null && _photos.changed) {
      setState(() => _photosSaving = true);
      photoFailed = !await photoProvider.save(itemId, uid, _photos);
      if (!mounted) return;
      setState(() => _photosSaving = false);
    }
    if (photoFailed) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'İlan gönderildi, fotoğraflar yüklenemedi; ilanı düzenleyerek tekrar ekleyin.',
          ),
        ),
      );
    }
    if (_editing) {
      _dirty = false;
      Navigator.of(context).pop();
      return;
    }
    if (!photoFailed) {
      messenger.showSnackBar(
        const SnackBar(content: Text('İlanınız onaya gönderildi.')),
      );
    }
    if (_asPage) {
      _dirty = false;
      Navigator.of(context).pop();
      return;
    }
    _resetForm();
  }

  void _resetForm() {
    final now = DateTime.now();
    // reset(): alanları boşaltır ve "etkileşim" durumunu sıfırlar; böylece
    // temizlenen alanlarda hemen "gerekli" hatası görünmez.
    _formKey.currentState?.reset();
    setState(() {
      _categoryId = null;
      _districtId = null;
      _homeApplied = false;
      _neighborhoodId = null;
      _location = null;
      _photos = _newDraft();
      _eventDate = DateTime(now.year, now.month, now.day);
      _date.text = formatDate(_eventDate);
      _dirty = false;
      _formEpoch++; // açılır listeleri ve doğrulama durumunu sıfırlar
    });
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Değişiklikler silinecek'),
        content: const Text(
          'Kaydetmeden çıkarsanız girdiğiniz bilgiler kaybolur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Çık'),
          ),
        ],
      ),
    );
    return discard == true;
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final ref = context.watch<ReferenceProvider>();
    // Yeni ilanda profildeki ilçe önerilir; kullanıcı değiştirebilir.
    final home = context.watch<AuthProvider>().profile?.districtId;
    if (!_editing &&
        !_homeApplied &&
        _districtId == null &&
        ref.activeDistricts.any((d) => d.id == home)) {
      _districtId = home;
      _homeApplied = true;
    }
    final busy = items.busy;
    final auto = AutovalidateMode.onUserInteraction;
    final noRef =
        !ref.loading &&
        (ref.activeCategories.isEmpty || ref.activeDistricts.isEmpty);

    Widget body;
    if (ref.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (noRef) {
      body = const EmptyState(
        icon: Icons.tune,
        title: 'İlan vermek için tanımlar gerekli.',
        message:
            'Kategori ve ilçe tanımlarının yönetici tarafından yüklenmesi gerekiyor.',
      );
    } else {
      final neighborhoods = _districtId == null
          ? const []
          : ref.neighborhoodsOf(_districtId!);
      body = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                FadeSlideIn.staggered(
                  0,
                  child: _TypeBanner(type: _type, editing: _editing),
                ),
                const SizedBox(height: AppSpacing.toBanner),
                FadeSlideIn.staggered(
                  1,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.tertiaryContainer,
                      borderRadius: BorderRadius.circular(AppSpacing.radius),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 20,
                          color: Theme.of(
                            context,
                          ).colorScheme.onTertiaryContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Kimlik, kart, IBAN veya telefon numarası yazmayın. Eşyanın ayırt edici '
                            'bir özelliğini açıklamada göstermeyin; talep edenden doğrulama '
                            'için kullanılacak.',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onTertiaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (items.error != null) ...[
                  const SizedBox(height: AppSpacing.toBanner),
                  ErrorBanner(message: items.error!),
                ],
                const SizedBox(height: AppSpacing.fieldGap),
                SegmentedButton<ItemType>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    selectedBackgroundColor: _typeColor(context, _type),
                    selectedForegroundColor: Colors.white,
                  ),
                  segments: const [
                    ButtonSegment(
                      value: ItemType.lost,
                      icon: Icon(Icons.search_off),
                      label: Text('Kaybettim'),
                    ),
                    ButtonSegment(
                      value: ItemType.found,
                      icon: Icon(Icons.inventory_2_outlined),
                      label: Text('Buldum'),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (busy || _editing)
                      ? null
                      : (s) => setState(() {
                          _type = s.first;
                          _dirty = true;
                        }),
                ),
                const SizedBox(height: AppSpacing.fieldGap),
                FadeSlideIn.staggered(
                  2,
                  child: _FormSection(
                    icon: Icons.inventory_2_outlined,
                    title: 'Eşya bilgileri',
                    children: [
                      TextFormField(
                        controller: _title,
                        focusNode: _titleFocus,
                        enabled: !busy,
                        autovalidateMode: auto,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'Başlık'),
                        validator: validateItemTitle,
                      ),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        key: ValueKey('cat$_formEpoch'),
                        initialValue: _categoryId,
                        decoration: InputDecoration(
                          labelText: 'Kategori',
                          errorText: _categoryError ? 'Kategori seçin.' : null,
                        ),
                        items: [
                          for (final c in ref.activeCategories)
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                        ],
                        onChanged: busy
                            ? null
                            : (v) => setState(() {
                                _categoryId = v;
                                _categoryError = false;
                                _dirty = true;
                              }),
                      ),
                      TextFormField(
                        controller: _desc,
                        focusNode: _descFocus,
                        enabled: !busy,
                        autovalidateMode: auto,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: 'Açıklama',
                        ),
                        validator: validateItemDescription,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.fieldGap),
                FadeSlideIn.staggered(
                  3,
                  child: _FormSection(
                    icon: Icons.place_outlined,
                    title: 'Nerede ve ne zaman',
                    children: [
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        key: ValueKey('dist$_formEpoch$_homeApplied'),
                        initialValue: _districtId,
                        decoration: InputDecoration(
                          labelText: 'İlçe',
                          errorText: _districtError ? 'İlçe seçin.' : null,
                        ),
                        items: [
                          for (final d in ref.activeDistricts)
                            DropdownMenuItem(value: d.id, child: Text(d.name)),
                        ],
                        onChanged: busy
                            ? null
                            : (v) => setState(() {
                                _districtId = v;
                                _neighborhoodId = null;
                                _districtError = false;
                                _dirty = true;
                              }),
                      ),
                      if (neighborhoods.isNotEmpty)
                        DropdownButtonFormField<String?>(
                          isExpanded: true,
                          key: ValueKey('nb$_districtId$_formEpoch'),
                          initialValue: _neighborhoodId,
                          decoration: const InputDecoration(
                            labelText: 'Mahalle (isteğe bağlı)',
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Belirtmek istemiyorum'),
                            ),
                            for (final n in neighborhoods)
                              DropdownMenuItem(
                                value: n.id,
                                child: Text(n.name),
                              ),
                          ],
                          onChanged: busy
                              ? null
                              : (v) => setState(() {
                                  _neighborhoodId = v;
                                  _dirty = true;
                                }),
                        ),
                      TextFormField(
                        controller: _date,
                        readOnly: true,
                        enabled: !busy,
                        decoration: InputDecoration(
                          labelText: _type == ItemType.lost
                              ? 'Kaybolma tarihi'
                              : 'Bulunma tarihi',
                          suffixIcon: const Icon(Icons.calendar_today_outlined),
                        ),
                        onTap: _pickDate,
                        validator: (_) =>
                            validateEventDate(_eventDate, DateTime.now()),
                      ),
                      if (_type == ItemType.found)
                        TextFormField(
                          controller: _note,
                          focusNode: _noteFocus,
                          enabled: !busy,
                          autovalidateMode: auto,
                          decoration: const InputDecoration(
                            labelText: 'Eşya şu an nerede? (isteğe bağlı)',
                          ),
                          validator: validateLocationNote,
                        ),
                      PhotosField(
                        draft: _photos,
                        enabled: !busy && !_photosSaving,
                      ),
                      LocationField(
                        value: _location,
                        enabled: !busy,
                        isFound: _type == ItemType.found,
                        onChanged: (v) => setState(() {
                          _location = v;
                          _dirty = true;
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.toButton),
                FadeSlideIn.staggered(
                  4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: AppSpacing.buttonHeight,
                        child: FilledButton.icon(
                          onPressed: busy ? null : _submit,
                          icon: busy
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_outlined),
                          label: Text(
                            _editing ? 'Yeniden gönder' : 'Onaya gönder',
                          ),
                        ),
                      ),
                      if (!_editing) ...[
                        const SizedBox(height: 8),
                        Text(
                          'İlanın moderatör onayından sonra yayınlanır.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final scaffold = Scaffold(
      appBar: AppBar(title: Text(_editing ? 'İlanı düzenle' : 'İlan Ver')),
      body: body,
    );
    if (!_editing && !_asPage) return scaffold;
    return PopScope(
      canPop: !_dirty && !busy,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || busy) return;
        final discard = await _confirmDiscard();
        if (!context.mounted) return;
        if (discard) Navigator.of(context).pop();
      },
      child: scaffold,
    );
  }
}

/// Tür rengi: Kayıp turuncu, Bulunan teal; beyaz metinle kontrast için koyulaştırılır.
Color _typeColor(BuildContext context, ItemType t) {
  final s = Theme.of(context).colorScheme;
  return Color.alphaBlend(
    Colors.black.withValues(alpha: 0.22),
    t == ItemType.lost ? s.tertiary : s.primary,
  );
}

/// Formun üstündeki türe göre renkli başlık kartı (tür değişince renk akar).
class _TypeBanner extends StatelessWidget {
  const _TypeBanner({required this.type, required this.editing});

  final ItemType type;
  final bool editing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lost = type == ItemType.lost;
    final base = lost ? theme.colorScheme.tertiary : theme.colorScheme.primary;
    final color = _typeColor(context, type);
    final (title, text) = editing
        ? ('İlanını güncelle', 'Düzenleyip yeniden onaya gönder.')
        : lost
        ? (
            'Kaybettiğin eşyayı duyur',
            'Bilgileri gir; moderatör onayından sonra yayınlanır.',
          )
        : (
            'Bulduğun eşyayı sahibine ulaştır',
            'Eşyanın nerede olduğunu yaz; sahibi seninle eşleşsin.',
          );
    return Semantics(
      header: true,
      child: AnimatedContainer(
        duration: AppMotion.normal,
        curve: AppMotion.enter,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [base, color],
          ),
          boxShadow: [
            BoxShadow(
              color: base.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Color(0x2EFFFFFF),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  lost ? Icons.search_off : Icons.inventory_2_outlined,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xE6FFFFFF),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// İkonlu başlıklı alan grubu kartı; alanlar arası boşluk otomatik.
class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.fieldGap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            for (final c in children) ...[
              const SizedBox(height: AppSpacing.fieldGap),
              c,
            ],
          ],
        ),
      ),
    );
  }
}
