import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

/// Sesli mesaj kaydı ve çalma
/// (docs/modules/messaging-notifications.md §8). Testlerde sahteleri verilir.
abstract class VoiceRecorder {
  /// Kayda başlar; mikrofon izni yoksa `false`.
  Future<bool> start();

  /// Kaydı bitirip ses verisini döndürür; kayıt yoksa `null`.
  Future<Uint8List?> stop();

  Future<void> cancel();
}

/// Aynı anda tek ses çalar; [playingId] değişimini bildirir.
abstract class VoicePlayer extends ChangeNotifier {
  String? get playingId;
  Future<void> play(String id, Uint8List bytes);
  Future<void> stop();
}

/// Geçici ses dosyası (iOS bayttan çalamadığı için dosya kullanılır).
File _tempFile(String name) => File('${Directory.systemTemp.path}/$name.m4a');

class RecordVoiceRecorder implements VoiceRecorder {
  AudioRecorder? _recorder;

  @override
  Future<bool> start() async {
    final r = _recorder ??= AudioRecorder();
    if (!await r.hasPermission()) return false;
    // 60 sn ≈ 240 KB: Firestore belge sınırının altında.
    await r.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 32000,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: _tempFile('voice_record').path,
    );
    return true;
  }

  @override
  Future<Uint8List?> stop() async {
    final path = await _recorder?.stop();
    if (path == null) return null;
    final file = File(path);
    final bytes = await file.readAsBytes();
    await file.delete();
    return bytes;
  }

  @override
  Future<void> cancel() async => _recorder?.cancel();
}

class AudioVoicePlayer extends VoicePlayer {
  AudioPlayer? _player;
  String? _playingId;

  @override
  String? get playingId => _playingId;

  @override
  Future<void> play(String id, Uint8List bytes) async {
    var player = _player;
    if (player == null) {
      player = _player = AudioPlayer();
      player.onPlayerComplete.listen((_) {
        _playingId = null;
        notifyListeners();
      });
    }
    await player.stop();
    final file = _tempFile('voice_play');
    await file.writeAsBytes(bytes, flush: true);
    await player.play(DeviceFileSource(file.path));
    _playingId = id;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    await _player?.stop();
    if (_playingId == null) return;
    _playingId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }
}
