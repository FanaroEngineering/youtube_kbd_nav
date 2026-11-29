import 'dart:js_interop' show JSPromiseToFuture;

import 'package:meta/meta.dart' show immutable;
import 'package:web/web.dart' show Document, HTMLVideoElement, document;

import '../utils/annotations.dart' show VisibleForTesting;

/// YouTube Shorts' player, which YouTube's own <kbd>Space</kbd> doesn't play
/// or pause (only its <kbd>k</kbd> does).
@immutable
class Shorts {
  final Document _document;

  Shorts({@VisibleForTesting.document() Document? doc})
    : _document = doc ?? document;

  /// The Short on screen: YouTube moves its single Shorts player from Short to
  /// Short.
  HTMLVideoElement? get _video =>
      _document.querySelector('#shorts-player video') as HTMLVideoElement?;

  /// Through the video itself, since the player's own methods (e.g.
  /// `pauseVideo()`) belong to YouTube's scripts, which the extension can't
  /// reach. YouTube's player follows the video's events, though.
  void togglePlayback() {
    final HTMLVideoElement? video = _video;
    if (video == null) return;

    if (video.paused) {
      // Fails when, e.g., a pause interrupts it, which is fine.
      video.play().toDart.ignore();
    } else {
      video.pause();
    }
  }
}
