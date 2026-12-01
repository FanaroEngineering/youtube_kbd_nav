import 'dart:async' show Future;
import 'dart:js_interop' show NumToJSExtension;

import 'package:test/test.dart' show expect, group, setUp, test;
import 'package:web/web.dart' show HTMLElement, document, window;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Player;

import 'utils.dart';

void main() {
  late HTMLElement playerDiv;
  late Player player;

  setUp(() {
    mount(videoPlayerHtml);
    playerDiv = find('#movie_player') as HTMLElement;
    player = Player();
  });

  group('Player Decoration |', () {
    test('Decorate unfocused player', () {
      player.decorateUnfocusedPlayer();

      expect(playerDiv.style.borderBottom, '0.5px solid rgb(72, 61, 139)');
      expect(playerDiv.style.borderWidth, '0.5px');
    });

    test('Decorate focused player', () {
      player.decorateFocusedPlayer();

      expect(playerDiv.style.borderBottom, '0.5px solid rgb(255, 140, 0)');
      expect(playerDiv.style.borderWidth, '0.5px');
    });

    test('The decoration follows the actual focus', () {
      player.decoratePlayer();
      expect(playerDiv.style.borderBottom, '0.5px solid rgb(72, 61, 139)');

      playerDiv.focus();
      player.decoratePlayer();
      expect(playerDiv.style.borderBottom, '0.5px solid rgb(255, 140, 0)');
    });

    test('Focusing and blurring the player updates the decoration', () async {
      player
        ..listenForOtherPlayerFocusEvents()
        // Calling it again (e.g. on another page navigation) must not add
        // the listeners twice.
        ..listenForOtherPlayerFocusEvents();

      playerDiv.focus();
      expect(playerDiv.style.borderBottom, '0.5px solid rgb(255, 140, 0)');

      playerDiv.blur();
      // Not right away, in case the focus comes back (see the focus lock).
      expect(playerDiv.style.borderBottom, '0.5px solid rgb(255, 140, 0)');
      await Future<void>.delayed(Duration.zero);
      expect(playerDiv.style.borderBottom, '0.5px solid rgb(72, 61, 139)');
    });
  });

  group('Player Focus |', () {
    test(
      'Focus inside the player (e.g. its settings) counts as its own',
      () async {
        player.listenForOtherPlayerFocusEvents();

        playerDiv.focus();
        expect(player.isFocused, true);

        (find('#settings') as HTMLElement).focus();
        await Future<void>.delayed(Duration.zero);

        expect(player.hasFocus, true);
        expect(player.isFocused, false);
        expect(playerDiv.style.borderBottom, '0.5px solid rgb(255, 140, 0)');

        player.blur();
        await Future<void>.delayed(Duration.zero);

        expect(player.hasFocus, false);
        expect(playerDiv.style.borderBottom, '0.5px solid rgb(72, 61, 139)');
      },
    );

    test('Focusing without scrolling to the player', () {
      final HTMLElement spacer = mount('<div style="height: 5000px"></div>');
      window.scrollTo(0.toJS, spacer.offsetTop + 4000);
      final double scrolledTo = window.scrollY;

      player.focus(scroll: false);

      expect(player.hasFocus, true);
      expect(window.scrollY, scrolledTo);
    });

    test('Toggles the focus on the player', () {
      player.togglePlayerFocus();
      expect(document.activeElement, playerDiv);

      player.togglePlayerFocus();
      expect(document.activeElement == playerDiv, false);
    });

    test('Is shown, unless YouTube hides it for a moment', () {
      expect(player.isShown, true);

      playerDiv.style.visibility = 'hidden';
      expect(player.isShown, false);

      playerDiv.style.visibility = '';
      expect(player.isShown, true);
    });

    test('Nothing breaks without a player', () {
      playerDiv.remove();

      player
        ..togglePlayerFocus()
        ..decoratePlayer()
        ..listenForOtherPlayerFocusEvents();
    });
  });

  group('Shorts Player |', () {
    late HTMLElement shortsPlayer;
    late Player shorts;

    setUp(() {
      mount(shortHtml);
      shortsPlayer = find('#shorts-player') as HTMLElement;
      shorts = Player.shorts();
    });

    test('Decorated at its top', () {
      shorts.decorateFocusedPlayer();
      expect(shortsPlayer.style.borderTop, '4px solid rgb(255, 140, 0)');
      expect(shortsPlayer.style.borderBottom, '');

      shorts.decorateUnfocusedPlayer();
      expect(shortsPlayer.style.borderTop, '4px solid rgb(72, 61, 139)');
    });

    test("The decoration doesn't make the player taller than the Short", () {
      final HTMLElement playerContainer =
          find('#player-container') as HTMLElement;
      shorts
        ..decorateFocusedPlayer()
        ..focus();
      expect(shortsPlayer.offsetHeight, playerContainer.clientHeight);
      expect(
        playerContainer.scrollTop,
        0,
        reason: 'scrolled to show the player whole, hiding the decoration',
      );
    });

    test("The Short's controls and buttons count as its own", () {
      shorts.focus();
      expect(document.activeElement, shortsPlayer);
      expect(shorts.isFocused, true);

      for (final String selectors in <String>['#mute', '#like']) {
        (find(selectors) as HTMLElement).focus();
        expect(shorts.hasFocus, true, reason: selectors);
        expect(shorts.isFocused, false, reason: selectors);
      }

      (find('#elsewhere') as HTMLElement).focus();
      expect(shorts.hasFocus, false);
    });

    test("The decoration follows the focus around the Short", () async {
      shorts
        ..listenForOtherPlayerFocusEvents()
        ..focus();
      expect(shortsPlayer.style.borderTop, '4px solid rgb(255, 140, 0)');

      (find('#like') as HTMLElement).focus();
      await Future<void>.delayed(Duration.zero);
      expect(shortsPlayer.style.borderTop, '4px solid rgb(255, 140, 0)');

      (find('#elsewhere') as HTMLElement).focus();
      await Future<void>.delayed(Duration.zero);
      expect(shortsPlayer.style.borderTop, '4px solid rgb(72, 61, 139)');
    });
  });
}

const String shortHtml = '''
  <ytd-reel-video-renderer-cow>
    <!-- Like YouTube's, which clips the player, with its rounded corners. -->
    <div id="player-container" style="height: 300px; overflow: hidden">
      <div id="shorts-player" tabindex="-1" style="height: 100%"><video></video></div>
    </div>
    <ytd-shorts-player-controls><button id="mute">Mute</button></ytd-shorts-player-controls>
    <reel-action-bar-view-model>
      <like-button-view-model><button id="like">Like</button></like-button-view-model>
    </reel-action-bar-view-model>
  </ytd-reel-video-renderer-cow>
  <button id="elsewhere">Elsewhere</button>
''';

const String videoPlayerHtml = '''
  <div id="movie_player" tabindex="-1">
    <video></video>
    <button id="settings">⚙</button>
  </div>
''';
