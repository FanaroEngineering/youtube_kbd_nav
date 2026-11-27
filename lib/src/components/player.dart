import 'dart:async' show Future;
import 'dart:js_interop'
    show FunctionToJSExportedDartFunction, JSObject, JSPromiseToFuture;
import 'dart:js_interop_unsafe' show JSObjectUnsafeUtilExtension;

import 'package:meta/meta.dart' show immutable;
import 'package:web/web.dart'
    show
        Document,
        Element,
        FocusEvent,
        FocusOptions,
        HTMLElement,
        HTMLVideoElement,
        Node,
        document;

import '../utils/annotations.dart' show VisibleForTesting;

@immutable
class Player {
  /// Marks the player once its focus listeners have been added: the
  /// `#movie_player` element survives YouTube's page navigations, so we would
  /// otherwise keep piling up listeners.
  static const String _listeningAttribute = 'data-youtube-kbd-nav-listening';

  final Document _document;

  Player({@VisibleForTesting.document() Document? doc})
    : _document = doc ?? document;

  HTMLElement? get _playerDiv =>
      _document.querySelector('#movie_player') as HTMLElement?;

  HTMLVideoElement? get _video =>
      (_document.querySelector('#movie_player video') ??
              _document.querySelector('video'))
          as HTMLVideoElement?;

  /// Firefox doesn't implement the Picture-in-Picture API (it has its own
  /// Picture-in-Picture button instead).
  bool get _pipSupported =>
      (_document as JSObject).has('pictureInPictureEnabled') &&
      _document.pictureInPictureEnabled;

  Future<void> togglePip() async {
    if (!_pipSupported) return;

    if (_document.pictureInPictureElement != null) {
      await _document.exitPictureInPicture().toDart;
    } else {
      await _video?.requestPictureInPicture().toDart;
    }
  }

  bool get exists => _playerDiv != null;

  /// Whether the focus is on the player, or on something inside it (e.g. its
  /// settings menu).
  bool get hasFocus => _contains(_document.activeElement);

  bool _contains(Node? node) {
    final HTMLElement? playerDiv = _playerDiv;
    return playerDiv != null && node != null && playerDiv.contains(node);
  }

  /// Moves the focus to the player, scrolling it into view unless [scroll] is
  /// `false`.
  void focus({bool scroll = true}) =>
      _playerDiv?.focus(FocusOptions(preventScroll: !scroll));

  /// Takes the focus away from the player, or from whatever inside it has it.
  void blur() {
    if (hasFocus) (_document.activeElement! as HTMLElement).blur();
  }

  void togglePlayerFocus() => hasFocus ? blur() : focus();

  void decorateUnfocusedPlayer() {
    _playerDiv?.style
      ?..borderBottom = '#483D8B solid'
      ..borderWidth = '0.5px';
  }

  void decorateFocusedPlayer() {
    _playerDiv?.style
      ?..borderBottom = '#FF8C00 solid'
      ..borderWidth = '0.5px';
  }

  /// Decorates the player according to whether it's currently focused.
  void decoratePlayer() =>
      hasFocus ? decorateFocusedPlayer() : decorateUnfocusedPlayer();

  /// `focusin` and `focusout` also bubble up from the player's own controls,
  /// and moving between those doesn't count as leaving the player.
  void listenForOtherPlayerFocusEvents() {
    final HTMLElement? playerDiv = _playerDiv;
    if (playerDiv == null || playerDiv.hasAttribute(_listeningAttribute)) {
      return;
    }

    playerDiv
      ..setAttribute(_listeningAttribute, '')
      ..addEventListener(
        'focusout',
        ((FocusEvent event) {
          final Element? newFocus = event.relatedTarget as Element?;
          if (!_contains(newFocus)) decorateUnfocusedPlayer();
        }).toJS,
      )
      ..addEventListener(
        'focusin',
        ((FocusEvent _) => decorateFocusedPlayer()).toJS,
      );
  }
}
