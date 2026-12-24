import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/reference_validators.dart';
import '../../core/validators.dart';
import '../../models/reference_models.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/review_card.dart';

/// Teslim noktası ekle/düzenle formu (docs/prompts/reference-data.md §6.2).
class DropOffPointFormScreen extends StatefulWidget {
  const DropOffPointFormScreen({super.key, this.existing});

  final DropOffPoint? existing;

  @override
  State<DropOffPointFormScreen> createState() => _DropOffPointFormScreenState();
}

class _DropOffPointFormScreenState extends State<DropOffPointFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _address = TextEditingController(text: widget.existing?.address);
  late final _hours = TextEditingController(
    text: widget.existing?.workingHours,
  );
  late final _phone = TextEditingController(text: widget.existing?.phone);
  final _nameFocus = FocusNode();
  final _addressFocus = FocusNode();
  final _hoursFocus = FocusNode();
  final _phoneFocus = FocusNode();
  late DropOffType _type = widget.existing?.type ?? DropOffType.municipality;
  late String? _districtId = widget.existing?.districtId;
  late bool _isActive = widget.existing?.isActive ?? true;
  bool _dirty = false;
  bool _districtError = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _address, _hours, _phone]) {
      // PopScope.canPop build sırasında okunduğu için kirlenme setState ile bildirilir.
      c.addListener(() {
        if (!_dirty) setState(() => _dirty = true);
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _address, _hours, _phone]) {
      c.dispose();
    }
    for (final f in [_nameFocus, _addressFocus, _hoursFocus, _phoneFocus]) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final ref = context.read<ReferenceProvider>();
    if (ref.busy) return;
    setState(() => _districtError = _districtId == null);
    final valid = _formKey.currentState!.validate();
    if (!valid || _districtId == null) {
      // İlk hatalı alana odaklan.
      if (validateRefName(_name.text, min: 3, max: 80) != null) {
        _nameFocus.requestFocus();
      } else if (validateAddress(_address.text) != null) {
        _addressFocus.requestFocus();
      } else if (validateWorkingHours(_hours.text) != null) {
        _hoursFocus.requestFocus();
      } else if (validatePhone(_phone.text) != null) {
        _phoneFocus.requestFocus();
      }
      return;
    }
    final hours = normalizeName(_hours.text);
    final phone = _phone.text.trim();
    final point = DropOffPoint(
      id: widget.existing?.id ?? '',
      name: normalizeName(_name.text),
      type: _type,
      districtId: _districtId!,
      address: normalizeName(_address.text),
      workingHours: hours.isEmpty ? null : hours,
      phone: phone.isEmpty ? null : phone,
      isActive: _isActive,
    );
    final ok = await ref.saveDropOffPoint(point);
    if (ok && mounted) {
      _dirty = false;
      Navigator.of(context).pop();
    }
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Değişiklikler silinecek'),
        content: const Text(
          'Kaydetmeden çıkarsanız girdiğiniz bilgiler kaybolur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Çık'),
          ),
        ],
      ),
    );
    return discard == true;
  }

  @override
  Widget build(BuildContext context) {
    final ref = context.watch<ReferenceProvider>();
    final busy = ref.busy;
    final districts = ref.activeDistricts;
    final current = ref.districts.where((d) => d.id == _districtId);
    final options = [
      ...districts,
      for (final d in current)
        if (!d.isActive) d,
    ];
    const auto = AutovalidateMode.onUserInteraction;
    return PopScope(
      canPop: !_dirty && !busy,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || busy) return;
        final discard = await _confirmDiscard();
        if (!context.mounted) return;
        if (discard) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.existing == null
                ? 'Teslim noktası ekle'
                : 'Teslim noktasını düzenle',
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.contentMaxWidth,
            ),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (ref.error != null) ...[
                      ErrorBanner(message: ref.error!),
                      const SizedBox(height: AppSpacing.toBanner),
                    ],
                    ReviewCard(
                      icon: Icons.storefront_outlined,
                      title: 'Nokta',
                      children: [
                        TextFormField(
                          controller: _name,
                          focusNode: _nameFocus,
                          enabled: !busy,
                          autovalidateMode: auto,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(labelText: 'Ad'),
                          validator: (v) => validateRefName(v, min: 3, max: 80),
                        ),
                        const SizedBox(height: AppSpacing.fieldGap),
                        DropdownButtonFormField<DropOffType>(
                          isExpanded: true,
                          initialValue: _type,
                          decoration: const InputDecoration(labelText: 'Tür'),
                          items: [
                            for (final t in DropOffType.values)
                              DropdownMenuItem(value: t, child: Text(t.label)),
                          ],
                          onChanged: busy
                              ? null
                              : (v) => setState(() {
                                  _type = v!;
                                  _dirty = true;
                                }),
                        ),
                      ],
                    ),
                    ReviewCard(
                      icon: Icons.place_outlined,
                      title: 'Konum',
                      tone: ActionTone.accent,
                      children: [
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _districtId,
                          decoration: InputDecoration(
                            labelText: 'İlçe',
                            errorText: _districtError ? 'İlçe seçin.' : null,
                          ),
                          items: [
                            for (final d in options)
                              DropdownMenuItem(
                                value: d.id,
                                child: Text(
                                  d.isActive ? d.name : '${d.name} (pasif)',
                                ),
                              ),
                          ],
                          onChanged: busy
                              ? null
                              : (v) => setState(() {
                                  _districtId = v;
                                  _districtError = false;
                                  _dirty = true;
                                }),
                        ),
                        const SizedBox(height: AppSpacing.fieldGap),
                        TextFormField(
                          controller: _address,
                          focusNode: _addressFocus,
                          enabled: !busy,
                          autovalidateMode: auto,
                          maxLines: 3,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(labelText: 'Adres'),
                          validator: validateAddress,
                        ),
                      ],
                    ),
                    ReviewCard(
                      icon: Icons.schedule,
                      title: 'İletişim ve durum',
                      children: [
                        TextFormField(
                          controller: _hours,
                          focusNode: _hoursFocus,
                          enabled: !busy,
                          autovalidateMode: auto,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Çalışma saatleri (isteğe bağlı)',
                          ),
                          validator: validateWorkingHours,
                        ),
                        const SizedBox(height: AppSpacing.fieldGap),
                        TextFormField(
                          controller: _phone,
                          focusNode: _phoneFocus,
                          enabled: !busy,
                          autovalidateMode: auto,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Telefon (isteğe bağlı)',
                          ),
                          validator: validatePhone,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Aktif'),
                          value: _isActive,
                          onChanged: busy
                              ? null
                              : (v) => setState(() {
                                  _isActive = v;
                                  _dirty = true;
                                }),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.fieldGap),
                    SizedBox(
                      height: AppSpacing.buttonHeight,
                      child: FilledButton(
                        onPressed: busy ? null : _submit,
                        child: busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Kaydet'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
