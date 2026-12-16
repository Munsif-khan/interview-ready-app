import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Speech-to-text: the user speaks.
///
/// Silence detection: after [silenceFor] without new words (and at least one word
/// heard) [onSilence] is called. Screens also show a manual "Done Speaking" button
/// so noisy places never block progress.
class SttService {
  final SpeechToText _stt = SpeechToText();
  final ValueNotifier<bool> listening = ValueNotifier<bool>(false);

  bool _available = false;
  bool _heard = false;
  Timer? _silenceTimer;
  Timer? _noSpeechTimer;
  void Function(String error)? _onError;

  bool get isListening => _stt.isListening;

  Future<bool> init() async {
    if (_available) return true;
    try {
      _available = await _stt.initialize(
        onError: (SpeechRecognitionError e) => _onError?.call(e.errorMsg),
        onStatus: (s) {
          listening.value = s == 'listening';
        },
      );
    } catch (_) {
      _available = false;
    }
    return _available;
  }

  /// Converts the plugin sound level (Android -2..10, iOS about -50..0) to 0..1.
  double _normalize(double level) {
    final v = level < -2 ? (level + 50) / 50 : level / 10;
    return v.clamp(0.0, 1.0).toDouble();
  }

  /// Starts listening. Returns false when speech recognition is not available.
  Future<bool> listen({
    required void Function(String text) onText,
    required void Function(double level) onLevel,
    void Function()? onSilence,
    void Function()? onNoSpeech,
    void Function(String error)? onError,
    Duration silenceFor = const Duration(seconds: 2),
    Duration noSpeechFor = const Duration(seconds: 10),
    Duration maxDuration = const Duration(minutes: 3),
  }) async {
    _onError = onError;
    if (!await init()) return false;
    _cancelTimers();
    _heard = false;

    _noSpeechTimer = Timer(noSpeechFor, () {
      if (!_heard) onNoSpeech?.call();
    });

    try {
      await _stt.listen(
        onResult: (r) {
          final text = r.recognizedWords;
          if (text.trim().isEmpty) return;
          _heard = true;
          _noSpeechTimer?.cancel();
          onText(text);
          _silenceTimer?.cancel();
          if (onSilence != null) {
            _silenceTimer = Timer(silenceFor, onSilence);
          }
        },
        onSoundLevelChange: (l) => onLevel(_normalize(l)),
        listenFor: maxDuration,
        pauseFor: const Duration(seconds: 8),
        localeId: 'en_US',
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  void _cancelTimers() {
    _silenceTimer?.cancel();
    _noSpeechTimer?.cancel();
    _silenceTimer = null;
    _noSpeechTimer = null;
  }

  Future<void> stop() async {
    _cancelTimers();
    try {
      await _stt.stop();
    } catch (_) {}
    listening.value = false;
  }

  Future<void> cancel() async {
    _cancelTimers();
    try {
      await _stt.cancel();
    } catch (_) {}
    listening.value = false;
  }

  void dispose() {
    _cancelTimers();
    _stt.cancel();
    listening.dispose();
  }
}
