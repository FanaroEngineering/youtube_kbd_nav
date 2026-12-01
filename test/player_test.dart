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

    test('Nothing breaks without a player', () {
      playerDiv.remove();

      player
        ..togglePlayerFocus()
        ..decoratePlayer()
        ..listenForOtherPlayerFocusEvents();
    });
  });
}

const String videoPlayerHtml = '''
  <div id="movie_player" tabindex="-1">
    <video></video>
    <button id="settings">⚙</button>
  </div>
''';
