import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/item_validators.dart';
import '../../core/validators.dart';
import '../../models/item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/items_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/item_card.dart';

/// İlan ver / düzenle (S-10). `existing == null` ise İlan Ver sekmesidir
/// (başarıda form temizlenir); doluysa düzenleme sayfasıdır (başarıda kapanır).
class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key, this.existing});

  final Item? existing;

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
  bool _dirty = false;
  bool _categoryError = false;
  bool _districtError = false;
  int _formEpoch = 0; // başarıdan sonra açılır listeleri sıfırlamak için

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final now = DateTime.now();
    _eventDate = e?.eventDate ?? DateTime(now.year, now.month, now.day);
    if (e != null) {
      _type = e.type;
      _title.text = e.title;
      _desc.text = e.description;
      _note.text = e.currentLocationNote ?? '';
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
    );
    final ok = _editing
        ? await items.update(widget.existing!.id, draft)
        : await items.create(draft, uid);
    if (!ok || !mounted) return;
    if (_editing) {
      _dirty = false;
      Navigator.of(context).pop();
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('İlanınız onaya gönderildi.')));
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
      _neighborhoodId = null;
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                  ),
                  child: Text(
                    'Kimlik, kart, IBAN veya telefon numarası yazmayın. Eşyanın ayırt edici '
                    'bir özelliğini açıklamada göstermeyin; talep edenden doğrulama '
                    'için kullanılacak.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onTertiaryContainer,
                    ),
                  ),
                ),
                if (items.error != null) ...[
                  const SizedBox(height: AppSpacing.toBanner),
                  ErrorBanner(message: items.error!),
                ],
                const SizedBox(height: AppSpacing.fieldGap),
                SegmentedButton<ItemType>(
                  segments: const [
                    ButtonSegment(
                      value: ItemType.lost,
                      label: Text('Kaybettim'),
                    ),
                    ButtonSegment(value: ItemType.found, label: Text('Buldum')),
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
                TextFormField(
                  controller: _title,
                  focusNode: _titleFocus,
                  enabled: !busy,
                  autovalidateMode: auto,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Başlık'),
                  validator: validateItemTitle,
                ),
                const SizedBox(height: AppSpacing.fieldGap),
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
                const SizedBox(height: AppSpacing.fieldGap),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  key: ValueKey('dist$_formEpoch'),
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
                if (neighborhoods.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.fieldGap),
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
                        DropdownMenuItem(value: n.id, child: Text(n.name)),
                    ],
                    onChanged: busy
                        ? null
                        : (v) => setState(() {
                            _neighborhoodId = v;
                            _dirty = true;
                          }),
                  ),
                ],
                const SizedBox(height: AppSpacing.fieldGap),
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
                const SizedBox(height: AppSpacing.fieldGap),
                TextFormField(
                  controller: _desc,
                  focusNode: _descFocus,
                  enabled: !busy,
                  autovalidateMode: auto,
                  maxLines: 5,
                  decoration: const InputDecoration(labelText: 'Açıklama'),
                  validator: validateItemDescription,
                ),
                if (_type == ItemType.found) ...[
                  const SizedBox(height: AppSpacing.fieldGap),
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
                ],
                const SizedBox(height: AppSpacing.toButton),
                SizedBox(
                  height: AppSpacing.buttonHeight,
                  child: FilledButton(
                    onPressed: busy ? null : _submit,
                    child: busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_editing ? 'Yeniden gönder' : 'Onaya gönder'),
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
    if (!_editing) return scaffold;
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
