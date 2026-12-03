import 'dart:async' show Future, Timer;
import 'dart:js_interop' show FunctionToJSExportedDartFunction;

import 'package:meta/meta.dart' show immutable;
import 'package:web/web.dart'
    show
        CSSStyleDeclaration,
        Document,
        Element,
        FocusEvent,
        FocusOptions,
        HTMLElement,
        HTMLVideoElement,
        Node,
        document,
        window;

import '../utils/annotations.dart' show VisibleForTesting;
import '../utils/dom.dart';
import '../utils/picture_in_picture.dart' show togglePictureInPicture;
import 'shorts.dart' show Shorts;

/// A video player, which can get the focus, so that YouTube's player shortcuts
/// act on it, and which shows whether it has it with a line along one of its
/// sides.
@immutable
class Player {
  /// Marks the player once its focus listeners have been added: its element
  /// survives YouTube's page navigations, so we would otherwise keep piling up
  /// listeners.
  static const String _listeningAttribute = 'data-youtube-kbd-nav-listening';

  /// How often to check whether the player is shown again, after YouTube hid
  /// it for a moment.
  static const Duration _shownCheckDelay = Duration(milliseconds: 100);
  static const int _shownChecks = 20;

  /// Once the player is shown again, `PlayerFocusLock` gives it the focus
  /// back on its next try, which is at most 100 ms away.
  static const Duration _focusBackDelay = Duration(milliseconds: 150);

  final Document _document;

  /// Finds the player itself, which gets the focus.
  final String _playerSelectors;

  /// Finds, from the player, the element around it with its controls, if
  /// they aren't inside the player itself.
  final String? _controlsAreaSelectors;

  /// The CSS property of the decoration, e.g. `border-bottom`.
  final String _decoratedBorder;

  final String _decorationWidth;

  /// Whether the decoration is drawn inside the player's box, rather than
  /// adding to its size.
  final bool _isDecoratedInside;

  /// Whether the player is decorated at all, which can be turned off.
  final bool Function() _isDecorated;

  /// The video page's player (`#movie_player`), whose controls are inside it,
  /// and which is decorated at its bottom, unless [isDecorated] says not to.
  Player({
    bool Function()? isDecorated,
    @VisibleForTesting.document() Document? doc,
  }) : _document = doc ?? document,
       _isDecorated = isDecorated ?? _always,
       _playerSelectors = '#movie_player',
       _controlsAreaSelectors = null,
       _decoratedBorder = 'border-bottom',
       _decorationWidth = '0.5px',
       _isDecoratedInside = false;

  /// The Shorts' player (`#shorts-player`), whose controls (e.g. its progress
  /// bar) and buttons (e.g. like) are around it, on the Short. It's decorated
  /// at its top, since the Short's channel and progress bar are at its bottom.
  ///
  /// Its decoration is thicker, since it would barely show along the Short's
  /// rounded corners otherwise, and it's drawn inside the player's box: the
  /// Short clips whatever goes past it, and would scroll its own box to show
  /// the player whole (e.g. when it gets the focus), hiding the decoration.
  Player.shorts({
    bool Function()? isDecorated,
    @VisibleForTesting.document() Document? doc,
  }) : _document = doc ?? document,
       _isDecorated = isDecorated ?? _always,
       _playerSelectors = '#shorts-player',
       _controlsAreaSelectors = Shorts.shortSelectors,
       _decoratedBorder = 'border-top',
       _decorationWidth = '2px',
       _isDecoratedInside = true;

  static bool _always() => true;

  HTMLElement? get _playerDiv =>
      _document.querySelector(_playerSelectors) as HTMLElement?;

  /// The player and its controls.
  Element? get _controlsArea {
    final HTMLElement? playerDiv = _playerDiv;
    final String? selectors = _controlsAreaSelectors;
    if (playerDiv == null || selectors == null) return playerDiv;
    return playerDiv.closest(selectors) ?? playerDiv;
  }

  HTMLVideoElement? get _video =>
      (_playerDiv?.querySelector('video') ?? _document.querySelector('video'))
          as HTMLVideoElement?;

  Future<void> togglePip() => togglePictureInPicture(_video, _document);

  bool get exists => _playerDiv != null;

  /// Whether the player is shown, and can therefore have the focus: YouTube
  /// sometimes hides it for a moment (e.g. while moving to the next Short),
  /// which also takes the focus away from it.
  bool get isShown {
    final HTMLElement? playerDiv = _playerDiv;
    return playerDiv != null &&
        playerDiv.isRendered &&
        window.getComputedStyle(playerDiv).visibility == 'visible';
  }

  /// Whether the focus is on the player, or on one of its controls (e.g. its
  /// settings menu).
  bool get hasFocus => _contains(_document.activeElement);

  /// Whether the focus is on the player itself, rather than on one of its
  /// controls.
  bool get isFocused {
    final HTMLElement? playerDiv = _playerDiv;
    return playerDiv != null && _document.activeElement == playerDiv;
  }

  bool _contains(Node? node) {
    final Element? controlsArea = _controlsArea;
    return controlsArea != null && node != null && controlsArea.contains(node);
  }

  /// Moves the focus to the player, scrolling it into view unless [scroll] is
  /// `false`.
  void focus({bool scroll = true}) =>
      _playerDiv?.focus(FocusOptions(preventScroll: !scroll));

  /// Takes the focus away from the player, or from whichever of its controls
  /// has it.
  void blur() {
    if (hasFocus) (_document.activeElement! as HTMLElement).blur();
  }

  void togglePlayerFocus() => hasFocus ? blur() : focus();

  void decorateUnfocusedPlayer() => _decorate('#483D8B solid');

  /// In YouTube's red (e.g. its logo's and its progress bar's).
  void decorateFocusedPlayer() => _decorate('#FF0033 solid');

  /// Or removes the decoration, if it's turned off.
  void _decorate(String border) {
    final CSSStyleDeclaration? style = _playerDiv?.style;
    if (style == null) return;
    if (!_isDecorated()) {
      style
        ..removeProperty(_decoratedBorder)
        ..removeProperty('border-width');
      if (_isDecoratedInside) style.removeProperty('box-sizing');
      return;
    }
    style
      ..setProperty(_decoratedBorder, border)
      ..borderWidth = _decorationWidth;
    if (_isDecoratedInside) style.boxSizing = 'border-box';
  }

  /// Decorates the player according to whether it's currently focused.
  void decoratePlayer() =>
      hasFocus ? decorateFocusedPlayer() : decorateUnfocusedPlayer();

  void _decorateOnceShown() {
    if (isShown) {
      decoratePlayer();
    } else {
      _decorateOnceShownAgain(_shownChecks);
    }
  }

  void _decorateOnceShownAgain(int checks) => Timer(_shownCheckDelay, () {
    if (isShown) {
      Timer(_focusBackDelay, decoratePlayer);
    } else if (checks > 1) {
      _decorateOnceShownAgain(checks - 1);
    } else {
      decoratePlayer();
    }
  });

  /// `focusin` and `focusout` also bubble up from the player's own controls,
  /// and moving between those doesn't count as leaving the player.
  ///
  /// Leaving the player only shows once the focus has had a chance to come
  /// back: `PlayerFocusLock` gives it back right after most clicks, or once
  /// the player is shown again, and the decoration would otherwise blink.
  void listenForOtherPlayerFocusEvents() {
    final Element? controlsArea = _controlsArea;
    if (controlsArea == null ||
        controlsArea.hasAttribute(_listeningAttribute)) {
      return;
    }

    controlsArea
      ..setAttribute(_listeningAttribute, '')
      ..addEventListener(
        'focusout',
        ((FocusEvent _) {
          Timer.run(_decorateOnceShown);
        }).toJS,
      )
      ..addEventListener(
        'focusin',
        ((FocusEvent _) => decorateFocusedPlayer()).toJS,
      );
  }
}
