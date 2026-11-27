import 'dart:async' show Future;
import 'dart:js_interop'
    show FunctionToJSExportedDartFunction, JSObject, JSPromiseToFuture;
import 'dart:js_interop_unsafe' show JSObjectUnsafeUtilExtension;

import 'package:meta/meta.dart' show immutable;
import 'package:web/web.dart'
    show Document, Event, HTMLElement, HTMLVideoElement, document;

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

  void togglePlayerFocus() {
    final HTMLElement? playerDiv = _playerDiv;
    if (playerDiv == null) return;

    _document.activeElement == playerDiv ? playerDiv.blur() : playerDiv.focus();
  }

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
  void decoratePlayer() => _document.activeElement == _playerDiv
      ? decorateFocusedPlayer()
      : decorateUnfocusedPlayer();

  void listenForOtherPlayerFocusEvents() {
    final HTMLElement? playerDiv = _playerDiv;
    if (playerDiv == null || playerDiv.hasAttribute(_listeningAttribute)) {
      return;
    }

    playerDiv
      ..setAttribute(_listeningAttribute, '')
      ..addEventListener('blur', ((Event _) => decorateUnfocusedPlayer()).toJS)
      ..addEventListener('focus', ((Event _) => decorateFocusedPlayer()).toJS);
  }

  /// Going fullscreen blurs the player, and leaving fullscreen focuses it.
  ///
  /// Should only be called once.
  void listenForFullscreenChanges() => _document.addEventListener(
    'fullscreenchange',
    ((Event _) => _document.fullscreenElement != null
            ? _playerDiv?.blur()
            : _playerDiv?.focus())
        .toJS,
  );
}
