import 'dart:async' show Future;
import 'dart:js_interop' show JSPromiseToFuture;

import 'package:meta/meta.dart' show immutable;
import 'package:web/web.dart'
    show
        Document,
        Element,
        HTMLAnchorElement,
        HTMLElement,
        HTMLStyleElement,
        HTMLVideoElement,
        document;

import '../utils/annotations.dart' show VisibleForTesting;
import '../utils/dom.dart';
import '../utils/picture_in_picture.dart' show togglePictureInPicture;
import '../utils/popups.dart' show Popups;
import 'thumbnails.dart' show Thumbnails;
import 'video_actions.dart' show VideoActions;

/// The Short on screen: its player, its buttons, and the panels its comments
/// and description open in.
///
/// Some of these rely on YouTube's (English) labels, as there's nothing else
/// telling the buttons and menu items apart.
@immutable
class Shorts implements VideoActions {
  /// Finds a Short, with its player, controls and buttons: YouTube has been
  /// trying out a new version of it (`-cow`), with its controls on top.
  static const String shortSelectors =
      'ytd-reel-video-renderer, ytd-reel-video-renderer-cow';

  static const String _expanded = 'ENGAGEMENT_PANEL_VISIBILITY_EXPANDED',
      _commentsPanel = 'engagement-panel-comments-section',
      _descriptionPanel = 'engagement-panel-structured-description';

  /// The style sheet that spaces out the Shorts' buttons.
  static const String _buttonsGapId = 'youtube-kbd-nav-shorts-buttons-gap';

  final Document _document;

  Shorts({@VisibleForTesting.document() Document? doc})
    : _document = doc ?? document;

  Popups get _popups => Popups(doc: _document);

  /// YouTube has a single Shorts player, which it moves to whichever Short is
  /// on screen.
  Element? get _player => _document.querySelector('#shorts-player');

  /// The Short's overlay, with its buttons and channel.
  Element? get _reel => _player?.closest(shortSelectors);

  HTMLVideoElement? get _video =>
      _player?.querySelector('video') as HTMLVideoElement?;

  Element? _panel(String targetId) => _document.querySelector(
    'ytd-shorts ytd-engagement-panel-section-list-renderer'
    '[target-id="$targetId"]',
  );

  bool _isExpanded(Element? panel) =>
      panel?.getAttribute('visibility') == _expanded;

  /// The "⋮" menu, with "Description" and "Save to playlist".
  Element? get _moreActionsButton =>
      _reel?.querySelector('#menu-button button');

  // --------------------------------------------------------------------------
  // Player

  /// Through the video itself, since the player's own methods (e.g.
  /// `pauseVideo()`) belong to YouTube's scripts, which the extension can't
  /// reach. YouTube's player follows the video's events, though.
  ///
  /// YouTube's own <kbd>Space</kbd> doesn't play or pause Shorts (only its
  /// <kbd>k</kbd> does).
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

  Future<void> togglePip() => togglePictureInPicture(_video, _document);

  // --------------------------------------------------------------------------
  // Buttons

  /// Moves the buttons on the Shorts' right (e.g. like) 4px further away from
  /// them, or back where YouTube puts them if [isOn] is `false`.
  ///
  /// With a style sheet, which also reaches the Shorts that YouTube adds as
  /// you scroll, and by shifting the buttons, since a margin would only widen
  /// their area towards the Short on some of YouTube's layouts.
  void spaceOutButtons({required bool isOn}) {
    final Element? styleSheet = _document.getElementById(_buttonsGapId);
    if (!isOn) {
      styleSheet?.remove();
    } else if (styleSheet == null) {
      (_document.head ?? _document.documentElement)?.appendChild(
        HTMLStyleElement()
          ..id = _buttonsGapId
          ..textContent =
              ':is($shortSelectors) reel-action-bar-view-model '
              '{ translate: 4px; }',
      );
    }
  }

  @override
  void like() => _reel?.querySelector('like-button-view-model button')?.click();

  /// YouTube doesn't always show a dislike button on Shorts, though.
  @override
  void dislike() =>
      _reel?.querySelector('dislike-button-view-model button')?.click();

  /// Subscribes, or starts unsubscribing: YouTube then asks for a
  /// confirmation, which you give by toggling again.
  @override
  Future<void> toggleSubscription() async {
    final Element? confirmUnsubscribe = _popups.unsubscribeConfirmation;
    if (confirmUnsubscribe != null) {
      confirmUnsubscribe.click();
      return;
    }

    final Element? button = _reel
        ?.queryAll('yt-reel-channel-bar-view-model button')
        .where((Element button) => button.normalizedText.contains('subscribe'))
        .firstOrNull;
    if (button == null) return;

    if (button.normalizedText.contains('subscribed')) {
      // Like on video pages, "Subscribed" might open a menu, whose last item
      // unsubscribes.
      await _popups.clickItem(
        button,
        (String label) => label.contains('unsubscribe'),
      );
    } else {
      button.click();
    }
  }

  @override
  String? get channelLink =>
      (_reel?.querySelector('yt-reel-channel-bar-view-model a[href]')
              as HTMLAnchorElement?)
          ?.href;

  /// Opens the "Save to playlist" dialog and checks the "Watch later"
  /// playlist.
  @override
  Future<void> addToWatchLater() async {
    final bool saveDialogOpened = await _popups.clickItem(
      _moreActionsButton,
      (String label) => label.startsWith('save'),
    );
    if (saveDialogOpened) {
      // The dialog's playlists are fetched from the network after it opens.
      final Element? watchLater = await waitFor(
        () => _popups.findItem(Thumbnails.isWatchLaterItem),
      );
      watchLater?.click();
    }
  }

  // --------------------------------------------------------------------------
  // Panels

  /// Opens the comments if needed, and focuses on the comment box, or leaves
  /// it if it's already focused.
  ///
  /// YouTube only creates the actual comment box once its placeholder is
  /// clicked.
  @override
  Future<void> commentBoxFocus() async {
    final HTMLElement? commentBox =
        _panel(
              _commentsPanel,
            )?.querySelector('ytd-comments [contenteditable="true"]')
            as HTMLElement?;
    if (commentBox != null && commentBox.isRendered) {
      _document.activeElement == commentBox
          ? commentBox.blur()
          : commentBox.focus();
      return;
    }

    if (!_isExpanded(_panel(_commentsPanel))) {
      _reel
          ?.queryAll('reel-action-bar-view-model button[aria-label]')
          .where(
            (Element button) => button
                .getAttribute('aria-label')!
                .toLowerCase()
                .contains('comment'),
          )
          .firstOrNull
          ?.click();
    }

    // The comments are fetched from the network after the panel opens.
    final Element? placeholder = await waitFor(() {
      final Element? placeholder = _panel(_commentsPanel)?.queryFirstOf(
        const <String>['#simplebox-placeholder', '#placeholder-area'],
      );
      return placeholder != null && placeholder.isRendered ? placeholder : null;
    });
    placeholder?.click();
  }

  @override
  Future<void> toggleDescription() async {
    final Element? description = _panel(_descriptionPanel);
    if (_isExpanded(description)) {
      description!.queryFirstOf(const <String>[
        '#visibility-button button',
        'button[aria-label="Close"]',
      ])?.click();
      return;
    }

    await _popups.clickItem(
      _moreActionsButton,
      (String label) => label == 'description',
    );
  }
}
