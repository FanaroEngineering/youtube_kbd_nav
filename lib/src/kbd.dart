import 'dart:async' show Future, Timer, unawaited;
import 'dart:js_interop'
    show
        FunctionToJSExportedDartFunction,
        JSAny,
        JSObject,
        JSPromiseToFuture,
        JSString,
        JSStringToString,
        NullableObjectUtilExtension;
import 'dart:js_interop_unsafe' show JSObjectUnsafeUtilExtension;

import 'package:web/web.dart'
    show CustomEvent, Event, KeyboardEvent, document, window;

import 'components/autoplay.dart' show Autoplay;
import 'components/cycle.dart' show Cycle;
import 'components/logo.dart' show Logo;
import 'components/player.dart' show Player;
import 'components/player_focus_lock.dart' show PlayerFocusLock;
import 'components/playlist.dart' show Playlist;
import 'components/shorts.dart' show Shorts;
import 'components/thumbnails.dart' show Thumbnails;
import 'components/url_handler.dart' show UrlHandler;
import 'components/video_actions.dart' show VideoActions;
import 'components/video_buttons.dart' show VideoButtons;
import 'settings/setting_storage.dart'
    show
        AutoplayStorage,
        ChromeSettingStorage,
        PlayerDecorationStorage,
        ShortcutStorage;
import 'shortcuts/command.dart' show Command;
import 'shortcuts/keymap.dart' show CommandMatch, Keymap;
import 'shortcuts/shortcut.dart' show Shortcut;
import 'utils/annotations.dart' show VisibleForTesting;
import 'utils/dom.dart';

class Kbd {
  Thumbnails _thumbnails = Thumbnails(tags: UrlHandler.tags(_url));
  final VideoButtons _videoButtons = VideoButtons();
  late final Player _player = Player(isDecorated: () => _decoratesPlayers);
  late final PlayerFocusLock _focusLock = PlayerFocusLock(
    player: _player,
    isActive: () => _onSwitch && _isVideo,
  );
  late final Player _shortsPlayer = Player.shorts(
    isDecorated: () => _decoratesPlayers,
  );
  late final PlayerFocusLock _shortsFocusLock = PlayerFocusLock(
    player: _shortsPlayer,
    isActive: () => _onSwitch && _isShorts,
  );
  final Playlist _playlist = Playlist();
  final Shorts _shorts = Shorts();
  final Logo _logo = const Logo();
  late final Autoplay _autoplay = Autoplay(onToggle: _saveAutoplay);
  AutoplayStorage? _autoplayStorage;

  /// Whether videos play by themselves once opened is only known once it's
  /// loaded.
  late final Future<void> _autoplayLoaded;
  bool _onSwitch = true;

  /// Whether the players show whether they have the focus, which they don't
  /// until it's turned on.
  bool _decoratesPlayers = false;

  /// The defaults, until the user's shortcuts are loaded.
  Keymap _keymap = Keymap.defaults();

  static final bool _isMac = window.navigator.userAgent.contains('Mac');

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

  /// The settings' storages default to the extension's storage, if there's
  /// one.
  ///
  /// The extension's script starts with the page, so that a video that starts
  /// playing by itself while the page loads can be paused before it's heard,
  /// and the rest waits for the page to be there.
  Kbd({
    @VisibleForTesting() ShortcutStorage? storage,
    @VisibleForTesting() AutoplayStorage? autoplayStorage,
    @VisibleForTesting() PlayerDecorationStorage? playerDecorationStorage,
  }) {
    _autoplayLoaded = _loadAutoplay(
      autoplayStorage ?? ChromeSettingStorage.autoplay(),
    );
    unawaited(
      _loadPlayerDecoration(
        playerDecorationStorage ?? ChromeSettingStorage.playerDecoration(),
      ),
    );
    _autoplay.listen();
    _openPage(isFirstPage: true);
    // As soon as YouTube starts opening a page, since Shorts can start
    // playing before it's done.
    window.addEventListener(
      'yt-navigate-start',
      ((Event event) => _openPage(url: _destination(event))).toJS,
    );

    if (document.readyState == 'loading') {
      document.addEventListener(
        'DOMContentLoaded',
        ((Event _) => _start(storage)).toJS,
      );
    } else {
      _start(storage);
    }
  }

  void _start(ShortcutStorage? storage) {
    _loadShortcuts(storage ?? ChromeSettingStorage.shortcuts());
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
      ((Event _) {
        _completeReset();
        _pageOpened();
      }).toJS,
    );
    document.body?.addEventListener(
      'keydown',
      ((KeyboardEvent event) => _handleKeyboardEvent(event)).toJS,
    );
    _focusLock.listen();
    _shortsFocusLock.listen();
  }

  void _loadShortcuts(ShortcutStorage? storage) {
    if (storage == null) return;

    storage.onChange((Keymap keymap) => _keymap = keymap);
    // Keeps the defaults if the shortcuts can't be loaded.
    storage
        .load()
        .then((Keymap keymap) => _keymap = keymap)
        .catchError((Object _) => _keymap);
  }

  Future<void> _loadAutoplay(AutoplayStorage? storage) async {
    _autoplayStorage = storage;
    if (storage == null) return;

    storage.onChange((bool isOn) => _autoplay.isOn = isOn);
    try {
      _autoplay.isOn = await storage.load();
    } on Object catch (_) {
      // Keeps YouTube's autoplay.
    }
  }

  Future<void> _loadPlayerDecoration(PlayerDecorationStorage? storage) async {
    if (storage == null) return;

    storage.onChange(_decoratePlayers);
    try {
      _decoratePlayers(await storage.load());
    } on Object catch (_) {
      // Keeps them undecorated.
    }
  }

  /// Decorates the players, or removes their decorations, including the one
  /// of the page that YouTube keeps in the background (e.g. the video page,
  /// while on Shorts).
  void _decoratePlayers(bool isOn) {
    _decoratesPlayers = isOn;
    _player.decoratePlayer();
    _shortsPlayer.decoratePlayer();
  }

  void _saveAutoplay(bool isOn) =>
      unawaited(_autoplayStorage?.save(isOn).catchError((Object _) {}));

  /// YouTube started opening the page at [url], or else the current one.
  ///
  /// Not when the extension is turned on, which would pause the video being
  /// watched.
  void _openPage({String? url, bool isFirstPage = false}) {
    final String page = url ?? _url;
    unawaited(
      _autoplayLoaded.then((_) {
        if (_onSwitch) _autoplay.pageOpening(page, isFirstPage: isFirstPage);
      }),
    );
  }

  /// YouTube's done opening the current page.
  void _pageOpened() {
    final String page = _url;
    unawaited(
      _autoplayLoaded.then((_) {
        if (_onSwitch) _autoplay.pageOpened(page);
      }),
    );
  }

  /// Where one of YouTube's navigations is going (e.g. `/shorts/<id>`), as
  /// its `yt-navigate-start` tells.
  static String? _destination(Event event) {
    final JSAny? detail = (event as CustomEvent).detail;
    if (detail == null || !detail.isA<JSObject>()) return null;
    final JSAny? url = (detail as JSObject)['url'];
    return url != null && url.isA<JSString>()
        ? UrlHandler.prefixedLink((url as JSString).toDart)
        : null;
  }

  void _toggleExtension() {
    _onSwitch = !_onSwitch;
    _completeReset();
    _logo.toggle();
  }

  void _handleKeyboardEvent(KeyboardEvent event) {
    final Shortcut? pressed = Shortcut.fromEvent(event);
    if (pressed == null) return;
    final CommandMatch? match = _keymap.match(pressed, isMac: _isMac);
    if (match == null) return;

    final Command command = match.command;
    if (!_onSwitch && command != Command.toggleExtension) return;
    if (_isTyping &&
        !(command.worksWhileTyping && match.shortcut.hasModifier)) {
      return;
    }

    // Otherwise, e.g., Space with the focus on the Short's progress bar would
    // also scroll down to the next Short.
    if (command == Command.shortsPlayback && _isShorts) event.preventDefault();

    _run(command, inNewTab: match.inNewTab);
  }

  void _completeReset() {
    _resetThumbnails();
    final (Player, PlayerFocusLock)? playerFocus = _playerFocus;
    if (playerFocus != null) {
      final (Player player, PlayerFocusLock focusLock) = playerFocus;
      player.listenForOtherPlayerFocusEvents();
      // A new video gets the focus, even if it had been released on the
      // previous one.
      focusLock.lockAndRefocus();
      player.decoratePlayer();
    }
    _shorts.spaceOutButtons(isOn: _onSwitch);
    if (_onSwitch && (_isVideo || _isShorts)) {
      _autoplay.showButton(_url);
    } else {
      _autoplay.removeButton();
    }
  }

  void _resetThumbnails() {
    _thumbnails.resetCurrentThumbnail();
    _thumbnails = Thumbnails(tags: UrlHandler.tags(_url));
  }

  /// Whether the user is typing somewhere, e.g. the search box or the comment
  /// box, in which case we shouldn't hijack the keys.
  bool get _isTyping => document.activeElement?.isTextField ?? false;

  Future<void> _run(Command command, {required bool inNewTab}) async {
    switch (command) {
      case Command.toggleExtension:
        _toggleExtension();
      case Command.notifications:
        _videoButtons.notificationPopUp();
      case Command.nextThumbnail:
        _thumbnails += const Cycle();
      case Command.previousThumbnail:
        _thumbnails -= const Cycle();
      case Command.openThumbnail:
        _navigate(_thumbnails.thumbnailLink, inNewTab: inNewTab);
      case Command.thumbnailChannel:
        // YouTube doesn't show the channels on a video page's thumbnails.
        if (!_isVideo) _navigate(_thumbnails.channelLink, inNewTab: inNewTab);
      case Command.addToWatchLater:
        await _addToWatchLater();
      case Command.home:
        _navigate(UrlHandler.youtubeHome, inNewTab: inNewTab);
      case Command.history:
        _navigate(UrlHandler.history, inNewTab: inNewTab);
      case Command.watchLater:
        _watchLater(inNewTab: inNewTab);
      case Command.subscribe:
        await _videoActions?.toggleSubscription();
      case Command.like:
        _videoActions?.like();
      case Command.dislike:
        _videoActions?.dislike();
      case Command.copyShortLink:
        await _copyVideoUrl();
      case Command.commentBox:
        await _videoActions?.commentBoxFocus();
      case Command.description:
        await _videoActions?.toggleDescription();
      case Command.videoChannel:
        _navigate(_videoActions?.channelLink, inNewTab: inNewTab);
      case Command.playerFocus:
        _togglePlayerFocus();
      case Command.pictureInPicture:
        if (_isVideo) {
          await _player.togglePip();
        } else if (_isShorts) {
          await _shorts.togglePip();
        }
      case Command.shortsPlayback:
        if (_isShorts) _shorts.togglePlayback();
    }
  }

  /// The selected thumbnail or, if there's none, the video being watched.
  Future<void> _addToWatchLater() async {
    if (!_thumbnails.cycles.uncycled) {
      await _thumbnails.addToWatchLater();
    } else {
      await _videoActions?.addToWatchLater();
    }
  }

  bool get _isVideo => UrlHandler.isVideo(_url);

  bool get _isShorts => UrlHandler.isShorts(_url);

  /// The player on screen, on a video page or a Short, and its focus lock.
  (Player, PlayerFocusLock)? get _playerFocus => _isVideo
      ? (_player, _focusLock)
      : _isShorts
      ? (_shortsPlayer, _shortsFocusLock)
      : null;

  /// The buttons of the video on screen, on a video page or a Short.
  VideoActions? get _videoActions => _isVideo
      ? _videoButtons
      : _isShorts
      ? _shorts
      : null;

  /// Navigates to [url], or opens it on a new tab.
  void _navigate(String? url, {required bool inNewTab}) {
    if (url == null) return;

    if (inNewTab) {
      window.open(url, '_blank', 'noreferrer');
    } else {
      window.location.href = url;
    }
  }

  Future<void> _copyVideoUrl() async {
    final String? shortLink = UrlHandler.shortenLink(_url);
    if ((_isVideo || _isShorts) && shortLink != null) {
      await window.navigator.clipboard.writeText(shortLink).toDart;
    }
  }

  /// The only way of taking the focus away from the player (see
  /// [PlayerFocusLock]), and of giving it back.
  ///
  /// Elsewhere (e.g. with the miniplayer), it's the video page's player.
  void _togglePlayerFocus() {
    final (Player player, PlayerFocusLock focusLock) =
        _playerFocus ?? (_player, _focusLock);
    // Once released, the focus can go to, e.g., the Short's like button,
    // which counts as one of the player's controls.
    final bool hasFocus =
        player.isFocused || (focusLock.isLocked && player.hasFocus);
    if (hasFocus) {
      focusLock.unlock();
      player.blur();
    } else {
      focusLock.lock();
      // A Short always fills the screen: there's nothing to scroll to.
      player.focus(scroll: !_isShorts);
    }
  }

  /// Goes to the Watch Later playlist, or, if already there, plays it.
  void _watchLater({required bool inNewTab}) => UrlHandler.isWatchLater(_url)
      ? _playlist.playAll()
      : _navigate(UrlHandler.watchLater, inNewTab: inNewTab);
}
