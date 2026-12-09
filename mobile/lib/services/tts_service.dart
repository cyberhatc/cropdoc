import "package:flutter_tts/flutter_tts.dart";

/// Text-to-speech read-out of advice (Phase 6: flutter_tts).
class TtsService {
  final TextToSpeech _tts = TextToSpeech.instance;

  Future<void> speak(String text) async {
    try {
      await _tts.setLanguage("en-US");
      await _tts.speak(text);
    } catch (_) {
      // TTS failure is non-fatal; UI should still work.
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
