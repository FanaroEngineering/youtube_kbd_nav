import 'dart:async' show Future;

/// What the shortcuts can do to the video on screen, be it on a video page
/// (`/watch`) or a Short.
abstract interface class VideoActions {
  void like();

  void dislike();

  /// Subscribes to the video's channel, or starts unsubscribing from it.
  Future<void> toggleSubscription();

  Future<void> addToWatchLater();

  /// Focuses on the comment box, or leaves it if it's already focused.
  Future<void> commentBoxFocus();

  /// Shows the video's description, or hides it.
  Future<void> toggleDescription();

  String? get channelLink;
}
