import 'package:flutter/material.dart';

import '../../models/chat_report.dart';
import '../../models/report.dart';
import '../../providers/chat_reports_provider.dart';
import '../../providers/reports_provider.dart';

/// "Şikayet et" formu. Gönderilince bilgi mesajı gösterilir.
Future<void> showReportDialog(
  BuildContext context,
  ReportsProvider reports,
  String itemId,
) async {
  await _show(
    context,
    _ReportDialog<ReportReason>(
      title: 'İlanı şikayet et',
      reasons: {for (final r in ReportReason.values) r: r.label},
      send: (reason, details) => reports.submit(itemId, reason, details),
    ),
  );
}

/// Sohbet şikayeti; moderatörün sohbeti göreceği açıkça yazar.
Future<void> showChatReportDialog(
  BuildContext context,
  ChatReportsProvider reports,
  String claimId,
) => _show(
  context,
  _ReportDialog<ChatReportReason>(
    title: 'Sohbeti şikayet et',
    notice: chatReportNotice,
    reasons: {for (final r in ChatReportReason.values) r: r.label},
    send: (reason, details) => reports.submit(claimId, reason, details),
  ),
);

const chatReportNotice =
    'Şikayet edince moderatör bu sohbetin tüm yazılı ve sesli mesajlarını '
    'görebilir.';

Future<void> _show(BuildContext context, Widget dialog) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = await showDialog<String>(
    context: context,
    builder: (_) => dialog,
  );
  if (message != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ReportDialog<T> extends StatefulWidget {
  const _ReportDialog({
    required this.title,
    required this.reasons,
    required this.send,
    this.notice,
  });

  final String title;
  final String? notice;
  final Map<T, String> reasons;

  /// Başarılıysa `null`, değilse gösterilecek hata.
  final Future<String?> Function(T reason, String details) send;

  @override
  State<_ReportDialog<T>> createState() => _ReportDialogState<T>();
}

class _ReportDialogState<T> extends State<_ReportDialog<T>> {
  final _key = GlobalKey<FormState>();
  final _details = TextEditingController();
  T? _reason;
  bool _sending = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    setState(() => _sending = true);
    final error = await widget.send(_reason as T, _details.text);
    if (mounted) {
      Navigator.of(context).pop(error ?? 'Şikayetin alındı. Teşekkürler.');
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    scrollable: true,
    content: Form(
      key: _key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.notice != null) ...[
            Text(widget.notice!),
            const SizedBox(height: 12),
          ],
          FormField<T>(
            validator: (_) => _reason == null ? 'Bir sebep seçin.' : null,
            builder: (field) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    for (final r in widget.reasons.entries)
                      ChoiceChip(
                        label: Text(r.value),
                        selected: _reason == r.key,
                        onSelected: (_) {
                          setState(() => _reason = r.key);
                          field.didChange(r.key);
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
