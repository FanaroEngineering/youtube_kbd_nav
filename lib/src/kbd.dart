import 'dart:async' show Future, Timer;
import 'dart:js_interop'
    show FunctionToJSExportedDartFunction, JSPromiseToFuture;

import 'package:web/web.dart' show Event, KeyboardEvent, document, window;

import 'components/cycle.dart' show Cycle;
import 'components/logo.dart' show Logo;
import 'components/player.dart' show Player;
import 'components/player_focus_lock.dart' show PlayerFocusLock;
import 'components/playlist.dart' show Playlist;
import 'components/thumbnails.dart' show Thumbnails;
import 'components/url_handler.dart' show UrlHandler;
import 'components/video_buttons.dart' show VideoButtons;
import 'utils/dom.dart';

class Kbd {
  Thumbnails _thumbnails = Thumbnails(tags: UrlHandler.tags(_url));
  final VideoButtons _videoButtons = VideoButtons();
  final Player _player = Player();
  late final PlayerFocusLock _focusLock = PlayerFocusLock(
    player: _player,
    isActive: () => _onSwitch && _isVideo,
  );
  final Playlist _playlist = Playlist();
  final Logo _logo = const Logo();
  bool _onSwitch = true;

  /// YouTube is a single-page app, so the URL changes without the page ever
  /// reloading.
  static String get _url => window.location.href;

  void _initialLogo() =>
      Timer.periodic(const Duration(milliseconds: 100), (Timer timer) {
        if (Logo.canBeInserted) {
          _logo.toggle();
          timer.cancel();
        }
      });

  Kbd() {
    _initialLogo();
    _completeReset();
    window.addEventListener('load', ((Event _) => _completeReset()).toJS);
    // YouTube's own events for its single-page navigations. When
    // `yt-navigate-start` fires, the previous page is still the one on screen,
    // and the new one only takes its place by `yt-navigate-finish`.
    window.addEventListener(
      'yt-navigate-start',
      ((Event _) => _resetThumbnails()).toJS,
    );
    window.addEventListener(
      'yt-navigate-finish',
      ((Event _) => _completeReset()).toJS,
    );
    document.body?.addEventListener(
      'keydown',
      ((KeyboardEvent event) => _handleKeyboardEvent(event)).toJS,
    );
    _focusLock.listen();
  }

  void _toggleExtension() {
    _onSwitch = !_onSwitch;
    _completeReset();
    _logo.toggle();
  }

  void _handleKeyboardEvent(KeyboardEvent event) {
    if (event.ctrlKey && event.key == '/') {
      _toggleExtension();
    } else if (_onSwitch && event.ctrlKey && event.key == '[' && _isTyping) {
      // Lets the comment box shortcut blur the comment box.
      _commentBoxFocus(event);
    } else if (_onSwitch && !_isTyping) {
      _keySwitch(event);
    }
  }

  void _completeReset() {
    _resetThumbnails();
    if (_isVideo) {
      _player.listenForOtherPlayerFocusEvents();
      // A new video gets the focus, even if it had been released on the
      // previous one.
      _focusLock.lockAndRefocus();
      _player.decoratePlayer();
    }
  }

  void _resetThumbnails() {
    _thumbnails.resetCurrentThumbnail();
    _thumbnails = Thumbnails(tags: UrlHandler.tags(_url));
  }

  /// Whether the user is typing somewhere, e.g. the search box or the comment
  /// box, in which case we shouldn't hijack the keys.
  bool get _isTyping => document.activeElement?.isTextField ?? false;

  Future<void> _keySwitch(KeyboardEvent event) async {
    switch (event.key) {
      case 'z':
        _thumbnailForwards();
      case 'x':
        _thumbnailBackwards();
      case 'q':
        _navigateHome(event);
      case 'Enter':
        _navigateThumbnailLink(event);
      case 'h':
        _navigateHistory(event);
      case '.':
        _watchLater(event);
      case 'e':
        await _toggleSubscription();
      case 'v':
        _like();
      case 'n':
        _dislike();
      case 'y':
        await _yShortcut(event);
      case 'b':
        await _copyVideoUrl();
      case '[':
        _commentBoxFocus(event);
      case ']':
        _toggleDescription(event);
      case ';':
        _navigateToChannel(event);
      case '=':
        _navigateToVideoChannel(event);
      case '\\':
        _togglePlayerFocus();
      case 'w':
        await _togglePip();
    }
  }

  Future<void> _yShortcut(KeyboardEvent event) async {
    if (!event.ctrlKey) {
      _notificationPopUp();
    } else if (!_thumbnails.cycles.uncycled) {
      await _thumbnails.addToWatchLater();
    } else if (_isVideo) {
      await _videoButtons.addToWatchLater();
    }
  }

  Future<void> _togglePip() async {
    if (_isVideo) await _player.togglePip();
  }

  bool get _isVideo => UrlHandler.isVideo(_url);

  void _thumbnailForwards() => _thumbnails = _thumbnails + const Cycle();

  void _thumbnailBackwards() => _thumbnails = _thumbnails - const Cycle();

  void _navigateHome(KeyboardEvent event) =>
      _navigate(UrlHandler.youtubeHome, event);

  void _navigateThumbnailLink(KeyboardEvent event) =>
      _navigate(_thumbnails.thumbnailLink, event);

  /// Navigates to [url], or opens it on a new tab if <kbd>Ctrl</kbd>
  /// (<kbd>⌘</kbd> on Macs) is pressed.
  void _navigate(String? url, KeyboardEvent event) {
    if (url == null) return;

    final bool modifierKey = window.navigator.userAgent.contains('Mac')
        ? event.metaKey
        : event.ctrlKey;

    if (modifierKey) {
      window.open(url, '_blank', 'noreferrer');
    } else {
      window.location.href = url;
    }
  }

  void _navigateHistory(KeyboardEvent event) =>
      _navigate(UrlHandler.history, event);

  Future<void> _toggleSubscription() async {
    if (_isVideo) await _videoButtons.toggleSubscription();
  }

  void _like() {
    if (_isVideo) _videoButtons.like();
  }

  void _dislike() {
    if (_isVideo) _videoButtons.dislike();
  }

  void _notificationPopUp() => _videoButtons.notificationPopUp();

  Future<void> _copyVideoUrl() async {
    final String? shortLink = UrlHandler.shortenLink(_url);
    if (_isVideo && shortLink != null) {
      await window.navigator.clipboard.writeText(shortLink).toDart;
    }
  }

  void _commentBoxFocus(KeyboardEvent event) {
    if (_isVideo && event.ctrlKey) _videoButtons.commentBoxFocus();
  }

  void _navigateToChannel(KeyboardEvent event) {
    if (!_isVideo) _navigate(_thumbnails.channelLink, event);
  }

  void _navigateToVideoChannel(KeyboardEvent event) {
    if (_isVideo) _navigate(_videoButtons.channelLink, event);
  }

  void _toggleDescription(KeyboardEvent event) {
    if (_isVideo && event.ctrlKey) _videoButtons.toggleDescription();
  }

  /// The only way of taking the focus away from the player (see
  /// [PlayerFocusLock]), and of giving it back.
  void _togglePlayerFocus() {
    if (_player.hasFocus) {
      _focusLock.unlock();
      _player.blur();
    } else {
      _focusLock.lock();
      _player.focus();
    }
  }

  /// Goes to the Watch Later playlist, or, if already there, plays it.
  void _watchLater(KeyboardEvent event) => UrlHandler.isWatchLater(_url)
      ? _playlist.playAll()
      : _navigate(UrlHandler.watchLater, event);
}
