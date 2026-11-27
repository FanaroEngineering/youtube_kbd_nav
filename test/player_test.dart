import 'package:test/test.dart' show expect, group, setUp, test;
import 'package:web/web.dart' show HTMLElement, document;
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

    test('Focusing and blurring the player updates the decoration', () {
      player
        ..listenForOtherPlayerFocusEvents()
        // Calling it again (e.g. on another page navigation) must not add
        // the listeners twice.
        ..listenForOtherPlayerFocusEvents();

      playerDiv.focus();
      expect(playerDiv.style.borderBottom, '0.5px solid rgb(255, 140, 0)');

      playerDiv.blur();
      expect(playerDiv.style.borderBottom, '0.5px solid rgb(72, 61, 139)');
    });
  });

  group('Player Focus |', () {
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
  </div>
''';
