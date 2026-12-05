import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays the Hindi voice-guidance prompts used across the kiosk screens
/// (QR scan, face scan, fingerprint, iris, printing, submission).
///
/// Only one prompt plays at a time: starting a new prompt stops whatever
/// is currently playing. Each prompt plays once and stops on its own when
/// the audio finishes (no looping) — call [stop] to cut it off early, e.g.
/// when the user leaves the screen or the step completes ahead of time.
class VoiceService {
  VoiceService._internal() {
    _player.onPlayerComplete.listen((_) => _finish());
  }

  static final VoiceService instance = VoiceService._internal();

  final AudioPlayer _player = AudioPlayer();

  /// Asset paths (relative to `assets/audio/`) for each guidance prompt.
  // static const String qrScan = 'qr_scan.mp3';
   static const String qrScan = 'qr_code.mp3';
  static const String faceScan = 'face_scan.mp3';
  static const String fingerprintScan = 'fingerprint_scan.mp3';
  static const String irisScan = 'iris_scan.mp3';
  static const String printing = 'printing.mp3';
  static const String submission = 'submission.mp3';
  static const String receipt = 'receipt.mp3';
  static const String omrMail = 'omr_mail.mp3';
  static const String answerSheetMail = 'answer_sheet_mail.mp3';
  static const String verifyDetails = 'verify_details.mp3';
  static const String bestWishes = 'best_wishes.mp3';

  /// Whoever started the current prompt (usually a screen's `State`).
  Object? _owner;

  /// Completes when the current prompt finishes, is stopped or is replaced.
  Completer<void>? _done;

  void _finish([Completer<void>? only]) {
    final done = _done;
    if (done == null || (only != null && !identical(done, only))) return;
    _done = null;
    if (!done.isCompleted) done.complete();
  }

  /// Plays [fileName] from `assets/audio/`, stopping any prompt already
  /// in progress first so prompts never overlap.
  ///
  /// Pass the calling screen's `State` as [owner] so its later [stop]
  /// only affects its own prompt. The returned future completes when the
  /// prompt finishes playing, is stopped, or is replaced by another one.
  Future<void> play(String fileName, {Object? owner}) {
    _finish();
    _owner = owner;
    final done = _done = Completer<void>();
    _start(fileName, done);
    return done.future;
  }

  Future<void> _start(String fileName, Completer<void> done) async {
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/$fileName'));
    } catch (e) {
      debugPrint('VoiceService: failed to play $fileName -> $e');
      _finish(done);
    }
  }

  /// Stops the prompt that is currently playing.
  ///
  /// When [owner] is given, only stops if that owner started the current
  /// prompt. Screens pass themselves here so that an outgoing screen's
  /// `dispose` (which runs after the next screen's `initState` during
  /// `pushReplacement` / `pushAndRemoveUntil`) doesn't cut off the next
  /// screen's prompt — even when both screens play the same file.
  Future<void> stop({Object? owner}) async {
    if (owner != null && !identical(owner, _owner)) return;
    _finish();
    try {
      await _player.stop();
    } catch (e) {
      debugPrint('VoiceService: failed to stop -> $e');
    }
  }

  void dispose() {
    _player.dispose();
  }
}
