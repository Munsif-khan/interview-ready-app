import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Text-to-speech: the AI interviewer speaks.
/// [speaking] is true while audio is playing (used to pause the microphone).
class TtsService {
  final FlutterTts _tts = FlutterTts();
  final ValueNotifier<bool> speaking = ValueNotifier<bool>(false);
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.46);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(true);
      _tts.setStartHandler(() => speaking.value = true);
      _tts.setCompletionHandler(() => speaking.value = false);
      _tts.setCancelHandler(() => speaking.value = false);
      _tts.setErrorHandler((_) => speaking.value = false);
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  /// 0.3 (slow) to 0.6 (fast). IELTS listening uses a slower, clear rate.
  Future<void> setRate(double rate) async {
    await init();
    try {
      await _tts.setSpeechRate(rate);
    } catch (_) {}
  }

  /// Speaks [text] and completes when the audio has finished.
  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    await init();
    try {
      await _tts.stop();
      speaking.value = true;
      await _tts.speak(text);
    } catch (_) {
      // If the phone has no TTS engine we simply continue without audio.
    } finally {
      speaking.value = false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
    speaking.value = false;
  }

  void dispose() {
    _tts.stop();
    speaking.dispose();
  }
}
