import 'package:flutter/material.dart';

import '../../models/report.dart';
import '../../providers/reports_provider.dart';

/// "Şikayet et" formu. Gönderilince bilgi mesajı gösterilir.
Future<void> showReportDialog(
  BuildContext context,
  ReportsProvider reports,
  String itemId,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = await showDialog<String>(
    context: context,
    builder: (_) => _ReportDialog(reports, itemId),
  );
  if (message != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ReportDialog extends StatefulWidget {
  const _ReportDialog(this.reports, this.itemId);

  final ReportsProvider reports;
  final String itemId;

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final _key = GlobalKey<FormState>();
  final _details = TextEditingController();
  ReportReason? _reason;
  bool _sending = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    setState(() => _sending = true);
    final error = await widget.reports.submit(
      widget.itemId,
      _reason!,
      _details.text,
    );
    if (mounted) {
      Navigator.of(context).pop(error ?? 'Şikayetin alındı. Teşekkürler.');
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('İlanı şikayet et'),
    scrollable: true,
    content: Form(
      key: _key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormField<ReportReason>(
            validator: (_) => _reason == null ? 'Bir sebep seçin.' : null,
            builder: (field) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    for (final r in ReportReason.values)
                      ChoiceChip(
                        label: Text(r.label),
                        selected: _reason == r,
                        onSelected: (_) {
                          setState(() => _reason = r);
                          field.didChange(r);
                        },
                      ),
                  ],
                ),
                if (field.hasError)
                  Text(
                    field.errorText!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _details,
            maxLines: 3,
            maxLength: maxReportDetails,
            validator: ReportsProvider.validateDetails,
            decoration: const InputDecoration(
              labelText: 'Açıklama (isteğe bağlı)',
              errorMaxLines: 3,
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Vazgeç'),
      ),
      FilledButton(
        onPressed: _sending ? null : _submit,
        child: const Text('Gönder'),
      ),
    ],
  );
}
