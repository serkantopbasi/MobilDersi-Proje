import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/message_models.dart';
import '../services/voice_service.dart';

/// "0:07" biçimi.
String formatSeconds(int s) =>
    '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

/// Sesli mesaj balonundaki oynat/durdur satırı.
class VoicePlayButton extends StatelessWidget {
  const VoicePlayButton({
    super.key,
    required this.id,
    required this.audio,
    required this.durationSec,
    required this.color,
  });

  final String id;
  final Uint8List audio;
  final int durationSec;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<VoicePlayer?>();
    final playing = player?.playingId == id;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: playing ? 'Durdur' : 'Sesli mesajı oynat',
          color: color,
          icon: Icon(playing ? Icons.stop_circle : Icons.play_circle, size: 32),
          onPressed: player == null
              ? null
              : () async {
                  try {
                    await (playing ? player.stop() : player.play(id, audio));
                  } catch (_) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Ses çalınamadı.')),
                    );
                  }
                },
        ),
        _Wave(seed: id.hashCode, color: color),
        const SizedBox(width: 8),
        Text(formatSeconds(durationSec), style: TextStyle(color: color)),
        const SizedBox(width: 4),
      ],
    );
  }
}

/// Süs amaçlı dalga çubukları (kayıttan ölçülmez).
class _Wave extends StatelessWidget {
  const _Wave({required this.seed, required this.color});

  final int seed;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 16; i++)
          Container(
            width: 3,
            height: 6 + ((seed >> (i % 12)) + i * 7) % 16 * 1.0,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
      ],
    ),
  );
}

/// Basılı tut → kaydet; bırak → gönder; sola kaydır → iptal; 60 sn'de gönder.
class VoiceRecordButton extends StatefulWidget {
  const VoiceRecordButton({
    super.key,
    required this.recorder,
    required this.onSend,
    required this.onRecordingChanged,
  });

  final VoiceRecorder recorder;
  final void Function(Uint8List audio, int durationSec) onSend;

  /// Kayıt sürerken geçen saniye; kayıt bitince `null`.
  final ValueChanged<int?> onRecordingChanged;

  /// Bu kadar sola kaydırılıp bırakılırsa kayıt silinir.
  static const cancelDistance = 80.0;

  @override
  State<VoiceRecordButton> createState() => _VoiceRecordButtonState();
}

class _VoiceRecordButtonState extends State<VoiceRecordButton> {
  Timer? _timer;
  int _seconds = 0;
  bool _held = false;
  bool _recording = false;
  bool _cancel = false;

  void _hint(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _start() async {
    _held = true;
    _cancel = false;
    bool allowed;
    try {
      allowed = await widget.recorder.start();
    } catch (_) {
      if (mounted) _hint('Kayıt başlatılamadı.');
      return;
    }
    if (!mounted) return;
    if (!allowed) {
      _hint(
        'Sesli mesaj için mikrofon izni gerekli. Ayarlardan izin verebilirsiniz.',
      );
      return;
    }
    // İzin penceresi açıkken parmak kalktıysa kayıt tutulmaz.
    if (!_held) {
      await widget.recorder.cancel();
      return;
    }
    _recording = true;
    _seconds = 0;
    widget.onRecordingChanged(0);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _seconds++;
      widget.onRecordingChanged(_seconds);
      if (_seconds >= maxVoiceSeconds) _finish();
    });
  }

  Future<void> _finish() async {
    _held = false;
    if (!_recording) return;
    _recording = false;
    _timer?.cancel();
    final seconds = _seconds;
    widget.onRecordingChanged(null);
    try {
      if (_cancel) {
        await widget.recorder.cancel();
      } else if (seconds < 1) {
        await widget.recorder.cancel();
        if (mounted) _hint('Kayıt çok kısa.');
      } else {
        final audio = await widget.recorder.stop();
        if (audio != null && mounted) widget.onSend(audio, seconds);
      }
    } catch (_) {
      if (mounted) _hint('Kayıt gönderilemedi.');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_recording) widget.recorder.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Sesli mesaj kaydetmek için basılı tutun',
      child: GestureDetector(
        onTap: () => _hint('Kaydetmek için basılı tutun.'),
        onLongPressStart: (_) => _start(),
        onLongPressMoveUpdate: (d) =>
            _cancel = d.offsetFromOrigin.dx < -VoiceRecordButton.cancelDistance,
        onLongPressEnd: (_) => _finish(),
        onLongPressCancel: () => _held = false,
        child: CircleAvatar(
          radius: 24,
          backgroundColor: scheme.primary,
          child: Icon(Icons.mic, color: scheme.onPrimary),
        ),
      ),
    );
  }
}
