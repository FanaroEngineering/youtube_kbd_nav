import 'dart:async' show Timer;
import 'dart:js_interop'
    show
        BoolToJSBoolean,
        FunctionToJSExportedDartFunction,
        JSArray,
        NullableObjectUtilExtension;

import 'package:web/web.dart'
    show
        Document,
        Element,
        Event,
        EventTarget,
        HTMLElement,
        HTMLVideoElement,
        MutationObserver,
        MutationObserverInit,
        MutationRecord,
        Node,
        document;

import '../utils/annotations.dart' show VisibleForTesting;
import 'shorts.dart' show Shorts;
import 'url_handler.dart' show UrlHandler;

/// YouTube's autoplay of the videos that get opened, on video pages and
/// Shorts, which a button in the player can turn off. On video pages, it's
/// next to YouTube's own Autoplay (which plays the next video once one ends,
/// and which this doesn't change).
///
/// With it off, a video that starts playing by itself once opened (or its ad)
/// gets paused right away, and only plays once started.
///
/// YouTube tells when it starts opening a page ([pageOpening]), and when it's
/// done ([pageOpened]).
class Autoplay {
  static const String _buttonId = 'youtube-kbd-nav-autoplay';
  static const String _svgNamespace = 'http://www.w3.org/2000/svg';

  /// The players of video pages and of Shorts.
  static const String _videoPlayer = '#movie_player',
      _shortsPlayer = '#shorts-player';

  /// A play icon (a triangle), crossed out while autoplay is off.
  static const String _playIcon = 'M8 5.5v13l10-6.5z',
      _crossedOutIcon = 'M4 4l16 16';

  /// Keeps its size in the Shorts' padded buttons, with the shadow of their
  /// own icons, which keeps them visible on bright videos.
  static const String _shortsIconStyle =
      'flex: none; filter: drop-shadow(0 1px 4px rgba(0, 0, 0, 0.3))';

  /// `HTMLMediaElement.HAVE_FUTURE_DATA`: the video is actually playing, rather
  /// than still loading, if it isn't paused.
  static const int _haveFutureData = 3;

  /// How long YouTube can still start the video again after it's done
  /// opening the page (e.g. a Short opened from another page, which it starts
  /// once more right after).
  static const Duration _openingTime = Duration(seconds: 1);

  final Document _document;
  final void Function(bool isOn) _onToggle;

  bool _isOn = true;

  /// The player of the page last opened.
  String _player = _videoPlayer;

  /// The video last opened, so that YouTube's events for the same page
  /// (e.g. once it's loaded) don't count as opening it again.
  String? _openedVideo;

  /// Whether the video just opened gets paused once it starts playing.
  bool _pausesNextStart = false;

  /// Whether the video just opened was paused, after it started by itself.
  bool _wasPaused = false;

  /// Whether YouTube's done opening the page: until then, the video gets
  /// paused each time it starts by itself, and only once afterwards.
  bool _isOpened = false;

  Timer? _openingTimer;

  /// Whether the player loaded a video since the page was opened: the one
  /// opened (or its ad), rather than one that was already playing (e.g. the
  /// previous Short, or the miniplayer's video once it's expanded).
  bool _hasLoaded = false;

  /// Whether the video ended, with nothing pressed since, in which case
  /// YouTube's own Autoplay is the one opening the next video.
  bool _hasEnded = false;

  /// [onToggle] is called when the button turns autoplay on or off.
  Autoplay({
    required void Function(bool isOn) onToggle,
    @VisibleForTesting.document() Document? doc,
  }) : _onToggle = onToggle,
       _document = doc ?? document;

  /// Whether videos play by themselves once opened, as on YouTube.
  bool get isOn => _isOn;

  set isOn(bool isOn) {
    _isOn = isOn;
    _updateButton();
  }

  static String _playerOf(String url) =>
      UrlHandler.isShorts(url) ? _shortsPlayer : _videoPlayer;

  bool _isInPlayer(EventTarget? target) =>
      target != null &&
      target.isA<Element>() &&
      (target as Element).closest(_player) != null;

  HTMLVideoElement? get _video =>
      _document.querySelector('$_player video') as HTMLVideoElement?;

  /// Media events don't bubble, but they still go through the document on
  /// their way down to the video.
  void listen() {
    _document
      ..addEventListener(
        'loadstart',
        ((Event event) {
          if (_isInPlayer(event.target)) _hasLoaded = true;
        }).toJS,
        true.toJS,
      )
      ..addEventListener(
        'playing',
        ((Event event) => _onPlaying(event)).toJS,
        true.toJS,
      )
      ..addEventListener(
        'ended',
        ((Event event) {
          if (_isInPlayer(event.target)) _hasEnded = true;
        }).toJS,
        true.toJS,
      );
    // Whatever plays once the user does something is theirs to play.
    for (final String type in <String>['pointerdown', 'keydown']) {
      _document.addEventListener(
        type,
        ((Event _) {
          _pausesNextStart = false;
          _hasEnded = false;
        }).toJS,
        true.toJS,
      );
    }
  }

  void _onPlaying(Event event) {
    if (!_pausesNextStart || !_hasLoaded || !_isInPlayer(event.target)) {
      return;
    }
    (event.target! as HTMLVideoElement).pause();
    _paused();
  }

  void _paused() {
    _wasPaused = true;
    if (_isOpened) _pausesNextStart = false;
  }

  /// YouTube started opening the page at [url]: keeps its video from playing
  /// by itself, if it's a video page or a Short, and autoplay is off.
  ///
  /// Shorts can start playing before YouTube's done opening them.
  ///
  /// [isFirstPage] tells that the page was loaded with the extension, whose
  /// script may only run once the video already started.
  void pageOpening(String url, {bool isFirstPage = false}) {
    final String? video = UrlHandler.videoId(url);
    final String player = _playerOf(url);
    if (video == _openedVideo && player == _player) return;
    _openedVideo = video;
    _player = player;

    final bool openedByYouTubesAutoplay = _hasEnded;
    _hasEnded = false;
    _pausesNextStart = false;
    _wasPaused = false;
    _isOpened = false;
    _openingTimer?.cancel();
    // The first page's video is the one opened, whether it's loaded yet or
    // not.
    _hasLoaded = isFirstPage;
    if (video == null || _isOn || openedByYouTubesAutoplay) return;

    _pausesNextStart = true;
    final HTMLVideoElement? playing = _video;
    if (isFirstPage &&
        playing != null &&
        !playing.paused &&
        playing.readyState >= _haveFutureData) {
      playing.pause();
      _paused();
    }
  }

  /// YouTube's done opening the page at [url], which it may not have told it
  /// started opening.
  ///
  /// It can still start the video again for a moment.
  void pageOpened(String url) {
    pageOpening(url);
    _openingTimer?.cancel();
    _openingTimer = Timer(_openingTime, () {
      _isOpened = true;
      if (_wasPaused) _pausesNextStart = false;
    });
  }

  // --------------------------------------------------------------------------
  // The button

  /// Made once, then moved to whichever player shows it.
  HTMLElement? _button;

  /// The player showing the button, while it's shown.
  String? _buttonPlayer;

  /// Puts the button back whenever YouTube renders the player's controls
  /// again, which it does with each Short.
  MutationObserver? _controlsObserver;

  /// Adds the button to the player of the page at [url], first among the
  /// player's buttons on the right (on video pages, before YouTube's own
  /// Autoplay), and keeps it there until it's removed.
  void showButton(String url) {
    _buttonPlayer = _playerOf(url);
    _placeButton();
    _controlsObserver ??= MutationObserver(
      ((JSArray<MutationRecord> _, MutationObserver _) => _placeButton()).toJS,
    )..observe(_document, MutationObserverInit(childList: true, subtree: true));
  }

  void removeButton() {
    _buttonPlayer = null;
    _controlsObserver?.disconnect();
    _controlsObserver = null;
    _button?.remove();
  }

  /// The player's buttons on the right, where the button goes.
  Element? _controlsOf(String player) {
    if (player == _shortsPlayer) {
      // Each Short has its own controls.
      return _document
          .querySelector(_shortsPlayer)
          ?.closest(Shorts.shortSelectors)
          ?.querySelector('ytd-shorts-player-controls #right-controls');
    }
    final Element? videoPlayer = _document.querySelector(_videoPlayer);
    return videoPlayer?.querySelector('.ytp-right-controls-left') ??
        videoPlayer?.querySelector('.ytp-right-controls');
  }

  /// Runs with each of YouTube's changes to the page, while the button is
  /// shown, so it only looks inside of the player.
  void _placeButton() {
    final String? player = _buttonPlayer;
    if (player == null) return;

    final Element? controls = _controlsOf(player);
    if (controls == null) {
      // E.g. moving from a video page to a Short, whose controls aren't
      // there yet.
      _button?.remove();
      return;
    }
    if (_button != null && controls.contains(_button)) return;

    final HTMLElement button = _button ??= _newButton();
    final bool isShorts = player == _shortsPlayer;
    button.className = isShorts
        // Looks like YouTube's own buttons there (e.g. play/pause).
        ? controls
                  .closest('ytd-shorts-player-controls')
                  ?.querySelector('button:not(#$_buttonId)')
                  ?.className ??
              ''
        : 'ytp-button';
    // The Shorts' controls let clicks through to the video, except on their
    // buttons.
    button.style.pointerEvents = isShorts ? 'auto' : '';
    button
        .querySelector('svg')
        ?.setAttribute('style', isShorts ? _shortsIconStyle : '');

    final Node? next =
        controls.querySelector('.ytp-autonav-toggle') ?? controls.firstChild;
    (next?.parentNode ?? controls).insertBefore(button, next);
    _updateButton();
  }

  HTMLElement _newButton() {
    final HTMLElement button =
        (_document.createElement('button') as HTMLElement)
          ..id = _buttonId
          ..appendChild(_icon());
    button.addEventListener(
      'click',
      ((Event _) {
        isOn = !_isOn;
        _onToggle(_isOn);
      }).toJS,
    );
    return button;
  }

  /// Built rather than parsed, since YouTube only lets trusted HTML in.
  Element _icon() {
    Element path(String data) =>
        _document.createElementNS(_svgNamespace, 'path')
          ..setAttribute('d', data);

    return _document.createElementNS(_svgNamespace, 'svg')
      ..setAttribute('viewBox', '0 0 24 24')
      ..setAttribute('width', '24')
      ..setAttribute('height', '24')
      ..setAttribute('fill', 'none')
      ..setAttribute('stroke', 'currentColor')
      ..setAttribute('stroke-width', '2')
      ..setAttribute('stroke-linecap', 'round')
      ..setAttribute('stroke-linejoin', 'round')
      ..appendChild(path(_playIcon))
      ..appendChild(
        path(_crossedOutIcon)..setAttribute('class', 'crossed-out'),
      );
  }

  void _updateButton() {
    final Element? button = _button;
    if (button == null) return;

    final String label =
        'Autoplay when opening videos is ${_isOn ? 'on' : 'off'}';
    button
      ..setAttribute('aria-label', label)
      ..setAttribute('title', label);
    final Element? crossedOut = button.querySelector('.crossed-out');
    if (_isOn) {
      crossedOut?.setAttribute('visibility', 'hidden');
    } else {
      crossedOut?.removeAttribute('visibility');
    }
  }
}
