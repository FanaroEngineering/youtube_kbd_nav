import 'dart:async' show Timer;
import 'dart:js_interop'
    show BoolToJSBoolean, FunctionToJSExportedDartFunction, JSBoolean;

import 'package:web/web.dart'
    show Document, Element, Event, FocusEvent, document;

import '../utils/annotations.dart' show VisibleForTesting;
import '../utils/dom.dart';
import 'player.dart' show Player;

/// Keeps the focus on the video player, so that YouTube's player shortcuts
/// (e.g. <kbd>Space</kbd> to play/pause, or the arrows to seek) keep working
/// whatever gets clicked on the page.
///
/// Clicks still do their thing: the focus only goes back to the player
/// afterwards. Only toggling the player's focus (<kbd>\\</kbd>) unlocks it.
///
/// The focus is left where it is, though, when it's on:
///
/// - a text field (e.g. the search box or a comment box), to be able to type;
/// - something inside the player (e.g. its settings menu);
/// - an open menu or dialog (e.g. "Save to..."), until it's closed; or
/// - an embedded frame (e.g. the live chat).
class PlayerFocusLock {
  static const String _popupsQuery =
      'ytd-popup-container, tp-yt-iron-dropdown, tp-yt-paper-dialog, '
      '[role="dialog"]';

  /// Some clicks only do their thing after a while (e.g. closing a menu after
  /// an animation), so clicks also get a second, later, check.
  static const Duration _afterClickDelay = Duration(milliseconds: 300);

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
      // the focus to nowhere (the `body`).
      ..addEventListener(
        'focusout',
        ((FocusEvent event) {
          if (event.relatedTarget == null) _refocusSoon();
        }).toJS,
        capture,
      )
      ..addEventListener(
        'click',
        ((Event _) {
          _refocusSoon();
          Timer(_afterClickDelay, refocus);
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
  void _refocusSoon() => Timer.run(refocus);

  /// Moves the focus back to the player, if the lock applies.
  void refocus() {
    if (!isLocked || !_isActive() || !_player.exists || _player.hasFocus) {
      return;
    }
    if (_focusShouldBeLeftAlone) return;

    // Without scrolling, e.g. when clicking on a comment far below the video.
    _player.focus(scroll: false);
  }

  bool get _focusShouldBeLeftAlone {
    final Element? focused = _document.activeElement;
    if (focused == null || focused == _document.body) return false;

    return focused.isTextField ||
        focused.tagName.toUpperCase() == 'IFRAME' ||
        focused.closest(_popupsQuery) != null;
  }
}
