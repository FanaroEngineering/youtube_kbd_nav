import 'dart:js_interop'
    show
        BoolToJSBoolean,
        FunctionToJSExportedDartFunction,
        NullableObjectUtilExtension;

import 'package:web/web.dart'
    show Document, Element, Event, EventTarget, HTMLVideoElement, document;

import '../utils/annotations.dart' show VisibleForTesting;
import 'url_handler.dart' show UrlHandler;

/// YouTube's autoplay of the videos that get opened, which a button in the
/// player can turn off, next to YouTube's own Autoplay (which plays the next
/// video once one ends, and which this doesn't change).
///
/// With it off, a video that starts playing by itself once opened (or its ad)
/// gets paused right away, and only plays once started.
class Autoplay {
  static const String _buttonId = 'youtube-kbd-nav-autoplay';
  static const String _playerSelectors = '#movie_player';
  static const String _svgNamespace = 'http://www.w3.org/2000/svg';

  /// A play icon (a triangle), crossed out while autoplay is off.
  static const String _playIcon = 'M8 5.5v13l10-6.5z',
      _crossedOutIcon = 'M4 4l16 16';

  /// `HTMLMediaElement.HAVE_FUTURE_DATA`: the video is actually playing, rather
  /// than still loading, if it isn't paused.
  static const int _haveFutureData = 3;

  final Document _document;
  final void Function(bool isOn) _onToggle;

  bool _isOn = true;

  /// The video last opened, so that YouTube's events for the same page
  /// (e.g. once it's loaded) don't count as opening it again.
  String? _openedVideo;

  /// Whether the video just opened gets paused once it starts playing.
  bool _pausesNextStart = false;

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

  bool _isInPlayer(EventTarget? target) =>
      target != null &&
      target.isA<Element>() &&
      (target as Element).closest(_playerSelectors) != null;

  HTMLVideoElement? get _video =>
      _document.querySelector('$_playerSelectors video') as HTMLVideoElement?;

  /// Media events don't bubble, but they still go through the document on
  /// their way down to the video.
  void listen() {
    _document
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
    if (!_pausesNextStart || !_isInPlayer(event.target)) return;
    _pausesNextStart = false;
    (event.target! as HTMLVideoElement).pause();
  }

  /// Keeps the video of the page at [url] from playing by itself, if it's a
  /// video page and autoplay is off.
  ///
  /// [isFirstPage] tells that the page was loaded with the extension, whose
  /// script only runs once the video may have already started.
  void pageOpened(String url, {bool isFirstPage = false}) {
    final String? video = UrlHandler.videoId(url);
    if (video == _openedVideo) return;
    _openedVideo = video;

    final bool openedByYouTubesAutoplay = _hasEnded;
    _hasEnded = false;
    _pausesNextStart = false;
    if (video == null || _isOn || openedByYouTubesAutoplay) return;

    final HTMLVideoElement? playing = _video;
    if (isFirstPage &&
        playing != null &&
        !playing.paused &&
        playing.readyState >= _haveFutureData) {
      playing.pause();
    } else {
      // On YouTube's own navigations, the player still has the previous video
      // for a moment.
      _pausesNextStart = true;
    }
  }

  // --------------------------------------------------------------------------
  // The button

  Element? get _button => _document.querySelector('#$_buttonId');

  /// Next to YouTube's own Autoplay, among the player's buttons on the right.
  Element? get _controls =>
      _document.querySelector('$_playerSelectors .ytp-right-controls-left') ??
      _document.querySelector('$_playerSelectors .ytp-right-controls');

  /// Adds the button to the player, unless it's already there.
  void showButton() {
    final Element? controls = _controls;
    if (controls == null || _button != null) return;

    final Element button = _document.createElement('button')
      ..id = _buttonId
      ..className = 'ytp-button'
      ..appendChild(_icon());
    button.addEventListener(
      'click',
      ((Event _) {
        isOn = !_isOn;
        _onToggle(_isOn);
      }).toJS,
    );
    final Element? youtubesAutoplay = controls.querySelector(
      '.ytp-autonav-toggle',
    );
    controls.insertBefore(
      button,
      youtubesAutoplay != null
          ? youtubesAutoplay.nextSibling
          : controls.firstChild,
    );
    _updateButton();
  }

  void removeButton() => _button?.remove();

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
