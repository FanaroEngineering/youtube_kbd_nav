import 'dart:async' show Timer;
import 'dart:js_interop'
    show BoolToJSBoolean, FunctionToJSExportedDartFunction, JSBoolean;

import 'package:web/web.dart'
    show Document, Element, Event, MouseEvent, document;

import '../utils/annotations.dart' show VisibleForTesting;
import '../utils/dom.dart';
import 'player.dart' show Player;

/// Keeps the focus on the video player, so that YouTube's player shortcuts
/// (e.g. <kbd>Space</kbd> to play/pause, or the arrows to seek) keep working
/// whatever gets clicked on the page.
///
/// Clicks still do their thing: the focus only goes back to the player
/// afterwards. That includes clicks on the player's own controls (e.g. its
/// progress bar), which would otherwise keep the focus, and take the arrows
/// over (e.g. to seek instead of changing the volume). Only toggling the
/// player's focus (<kbd>\\</kbd>) unlocks it.
///
/// The focus is left where it is, though, when it's on:
///
/// - a text field (e.g. the search box or a comment box), to be able to type;
/// - one of the player's controls, when the keyboard moved it there (e.g.
///   tabbing through them);
/// - an open menu or dialog (e.g. "Save to...", or the player's settings),
///   until it's closed; or
/// - an embedded frame (e.g. the live chat).
class PlayerFocusLock {
  static const String _popupsQuery =
      'ytd-popup-container, tp-yt-iron-dropdown, tp-yt-paper-dialog, '
      '[role="dialog"], [role="menu"]';

  /// Some clicks only do their thing after a while (e.g. closing a menu after
  /// an animation), so clicks also get a second, later, check.
  static const Duration _afterClickDelay = Duration(milliseconds: 300);

  /// The player can't take the focus while YouTube hides it for a moment
  /// (e.g. for about 200 ms while moving to the next Short, which is also
  /// when the browser takes the focus away from it), so the lock keeps trying
  /// for a while.
  static const Duration _retryDelay = Duration(milliseconds: 100);
  static const int _retries = 20;

  final Player _player;
  final Document _document;
  final bool Function() _isActive;

  bool isLocked = true;

  /// [isActive] tells whether the lock should currently apply, e.g. whether
  /// we're on a video page.
  PlayerFocusLock({
    required Player player,
    required bool Function() isActive,
    @VisibleForTesting.document() Document? doc,
  }) : _player = player,
       _isActive = isActive,
       _document = doc ?? document;

  /// Should only be called once.
  void listen() {
    // Listening during the capture phase, so that YouTube stopping the
    // events' propagation doesn't hide them from us.
    final JSBoolean capture = true.toJS;
    _document
      ..addEventListener('focusin', ((Event _) => _refocusSoon()).toJS, capture)
      // Clicking on something that can't be focused (e.g. some text) moves
      // the focus to nowhere (the `body`), without any `focusin`.
      //
      // This also runs before the player's own `focusout` listener, which
      // then finds the focus already back, instead of making the player's
      // decoration blink (see `Player.listenForOtherPlayerFocusEvents`).
      ..addEventListener(
        'focusout',
        ((Event _) => _refocusSoon()).toJS,
        capture,
      )
      ..addEventListener(
        'click',
        ((MouseEvent event) {
          // Clicks from the keyboard (e.g. Enter on a button) have no
          // `detail`.
          final bool byPointer = event.detail > 0;
          _refocusSoon(afterClick: byPointer);
          Timer(_afterClickDelay, () => refocus(afterClick: byPointer));
        }).toJS,
        capture,
      );
  }

  void lock() => isLocked = true;

  void unlock() => isLocked = false;

  /// Locks, and moves the focus to the player, unless it's somewhere it should
  /// be left alone (e.g. the user is typing in the search box).
  void lockAndRefocus() {
    lock();
    refocus();
  }

  /// Lets whatever moved the focus (e.g. a click) finish what it's doing.
  void _refocusSoon({bool afterClick = false}) =>
      Timer.run(() => refocus(afterClick: afterClick));

  /// Moves the focus back to the player, if the lock applies.
  ///
  /// [afterClick] tells whether the mouse (or a finger) just clicked, in which
  /// case the player's controls give the focus back too.
  void refocus({bool afterClick = false}) =>
      _refocus(afterClick: afterClick, retries: _retries);

  void _refocus({required bool afterClick, required int retries}) {
    if (!isLocked ||
        !_isActive() ||
        !_player.exists ||
        _player.isFocused ||
        (_player.hasFocus && !afterClick)) {
      return;
    }
    if (_focusShouldBeLeftAlone) return;

    // Without scrolling, e.g. when clicking on a comment far below the video.
    _player.focus(scroll: false);

    if (!_player.isFocused && retries > 0) {
      Timer(
        _retryDelay,
        () => _refocus(afterClick: afterClick, retries: retries - 1),
      );
    }
  }

  bool get _focusShouldBeLeftAlone {
    final Element? focused = _document.activeElement;
    if (focused == null || focused == _document.body) return false;

    return focused.isTextField ||
        focused.tagName.toUpperCase() == 'IFRAME' ||
        // Closed menus can keep the focus, on something no longer shown.
        (focused.closest(_popupsQuery) != null && focused.isRendered);
  }
}
