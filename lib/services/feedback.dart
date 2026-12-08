import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'settings.dart';

enum Sfx { tap, key, success, reminder, error }

/// UI sounds (original, synthesised by tool/make_sounds.py, CC0) + haptics.
class FeedbackService {
  FeedbackService(this._settings);
  final AppSettings Function() _settings;
  final _players = <Sfx, AudioPlayer>{};
  static bool disabledForTests = false;

  AudioPlayer _player(Sfx s) => _players.putIfAbsent(s, () {
        final p = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
        p.setPlayerMode(PlayerMode.lowLatency).catchError((_) {});
        return p;
      });

  Future<void> play(Sfx s) async {
    final st = _settings();
    if (st.haptics) {
      switch (s) {
        case Sfx.success:
          HapticFeedback.mediumImpact();
        case Sfx.error:
          HapticFeedback.heavyImpact();
        case Sfx.key:
          HapticFeedback.selectionClick();
        default:
          HapticFeedback.lightImpact();
      }
    }
    if (!st.sounds || disabledForTests) return;
    try {
      final p = _player(s);
      await p.stop();
      await p.play(AssetSource('sounds/${s.name}.wav'), volume: s == Sfx.key || s == Sfx.tap ? 0.5 : 0.9);
    } catch (_) {
      // Sound is decoration; never crash a flow because audio failed.
    }
  }
}

final feedbackProvider = Provider<FeedbackService>((ref) => FeedbackService(() => ref.read(settingsProvider)));
