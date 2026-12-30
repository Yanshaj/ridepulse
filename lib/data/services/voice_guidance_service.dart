import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/route_models.dart';

/// Real turn-by-turn voice guidance powered by device TTS (Google Maps style).
class VoiceGuidanceService {
  static const String _mutedPrefKey = 'ridepulse_voice_muted';

  FlutterTts? _tts;
  bool _initialized = false;
  bool _isMuted = false;

  // Track which announcements have already fired per step to avoid repeating.
  int _lastStepIndex = -1;
  bool _announcedFar = false;
  bool _announcedApproach = false;
  bool _announcedImmediate = false;
  bool _announcedArrival = false;

  bool get isMuted => _isMuted;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      _isMuted = prefs.getBool(_mutedPrefKey) ?? false;
    } catch (_) {}

    try {
      final tts = FlutterTts();
      _tts = tts;
      await tts.setLanguage('en-US');
      await tts.setSpeechRate(0.48);
      await tts.setVolume(1.0);
      await tts.setPitch(1.0);
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        await tts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [
            IosTextToSpeechAudioCategoryOptions.mixWithOthers,
            IosTextToSpeechAudioCategoryOptions.duckOthers,
          ],
          IosTextToSpeechAudioMode.voicePrompt,
        );
      }
    } catch (e) {
      debugPrint('[VoiceGuidance] TTS unavailable: $e');
      _tts = null;
    }
  }

  void resetForNewRoute() {
    _lastStepIndex = -1;
    _announcedFar = false;
    _announcedApproach = false;
    _announcedImmediate = false;
    _announcedArrival = false;
  }

  Future<bool> toggleMute() async {
    _isMuted = !_isMuted;
    if (_isMuted) {
      await stop();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_mutedPrefKey, _isMuted);
    } catch (_) {}
    return _isMuted;
  }

  Future<void> stop() async {
    try {
      await _tts?.stop();
    } catch (_) {}
  }

  Future<void> speak(String text) async {
    if (_isMuted || text.trim().isEmpty) return;
    if (!_initialized) await init();
    try {
      await _tts?.stop();
      await _tts?.speak(text);
    } catch (e) {
      debugPrint('[VoiceGuidance] Speak error: $e');
    }
  }

  /// Smart Google Maps-style announcement logic for the active step.
  Future<void> updateForProgress({
    required RouteStep? currentStep,
    required int stepIndex,
    required double distanceToStepMeters,
    required bool hasArrived,
    required String destinationName,
  }) async {
    if (_isMuted) return;

    if (hasArrived) {
      if (!_announcedArrival) {
        _announcedArrival = true;
        await speak('You have arrived at $destinationName.');
      }
      return;
    }

    if (currentStep == null) return;

    if (stepIndex != _lastStepIndex) {
      _lastStepIndex = stepIndex;
      _announcedFar = false;
      _announcedApproach = false;
      _announcedImmediate = false;
    }

    final instruction = currentStep.instruction;
    if (currentStep.maneuverType == 'depart' && !_announcedFar) {
      _announcedFar = true;
      await speak(instruction);
      return;
    }

    if (distanceToStepMeters <= 60 && !_announcedImmediate) {
      _announcedImmediate = true;
      _announcedApproach = true;
      _announcedFar = true;
      await speak(instruction);
    } else if (distanceToStepMeters <= 250 &&
        distanceToStepMeters > 60 &&
        !_announcedApproach) {
      _announcedApproach = true;
      await speak('In 200 meters, $instruction');
    } else if (distanceToStepMeters <= 900 &&
        distanceToStepMeters > 450 &&
        !_announcedFar) {
      _announcedFar = true;
      final rounded = (distanceToStepMeters / 100).round() * 100;
      await speak('In $rounded meters, $instruction');
    }
  }

  Future<void> dispose() async {
    await stop();
  }
}
