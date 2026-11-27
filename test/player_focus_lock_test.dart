import 'dart:async' show Future;

import 'package:test/test.dart' show addTearDown, expect, group, setUp, test;
import 'package:web/web.dart' show HTMLElement, document, window;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart'
    show Player, PlayerFocusLock;

import 'utils.dart';

void main() {
  late HTMLElement playerDiv;
  late PlayerFocusLock lock;
  late bool isVideoPage;

  /// Long enough for the lock's delayed check after clicks.
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  HTMLElement element(String selectors) => find(selectors) as HTMLElement;

  /// Focuses on and clicks [selectors], like the mouse would.
  Future<void> clickOn(String selectors) async {
    element(selectors)
      ..focus()
      ..click();
    await settle();
  }

  setUp(() {
    mount(pageHtml);
    playerDiv = element('#movie_player');
    isVideoPage = true;
    // The document outlives each test, and so do the listeners on it, so the
    // previous tests' locks need to be turned off.
    bool isCurrentTest = true;
    addTearDown(() => isCurrentTest = false);
    lock = PlayerFocusLock(
      player: Player(),
      isActive: () => isCurrentTest && isVideoPage,
    )..listen();
    playerDiv.focus();
  });

  group('Gives the focus back to the player |', () {
    test('after clicking on a button, which still gets clicked', () async {
      final int Function() clicks = countClicks(find('#like'));

      await clickOn('#like');

      expect(clicks(), 1);
      expect(document.activeElement, playerDiv);
    });

    test('after clicking on something that can\'t be focused', () async {
      // Clicking on some text moves the focus to the `body`.
      playerDiv.blur();
      await settle();

      expect(document.activeElement, playerDiv);
    });

    test('once a menu is closed', () async {
      await clickOn('#menu-item');
      expect(document.activeElement, find('#menu-item'));

      element('tp-yt-iron-dropdown').setAttribute('hidden', '');
      document.body!.click();
      await settle();

      expect(document.activeElement, playerDiv);
    });

    test('without scrolling back up to the player', () async {
      element('#comment-like').scrollIntoView();
      final double scrolledTo = window.scrollY;

      await clickOn('#comment-like');

      expect(document.activeElement, playerDiv);
      expect(window.scrollY, scrolledTo);
    });

    test('when locking it again', () {
      element('#like').focus();
      lock
        ..unlock()
        ..lockAndRefocus();

      expect(document.activeElement, playerDiv);
    });
  });

  group('Leaves the focus alone |', () {
    for (final String selectors in <String>[
      '#search',
      '#comment-box',
      '#settings',
      '#menu-item',
      '#live-chat',
    ]) {
      test('on $selectors', () async {
        await clickOn(selectors);

        expect(document.activeElement, find(selectors));
      });
    }

    test('when locking it again while typing', () async {
      await clickOn('#search');
      lock.lockAndRefocus();

      expect(document.activeElement, find('#search'));
    });

    test('once unlocked', () async {
      lock.unlock();

      await clickOn('#like');

      expect(document.activeElement, find('#like'));
    });

    test('outside of video pages', () async {
      isVideoPage = false;

      await clickOn('#like');

      expect(document.activeElement, find('#like'));
    });
  });
}

const String pageHtml = '''
  <input id="search" name="search_query">
  <div id="movie_player" tabindex="-1">
    <video></video>
    <button id="settings">⚙</button>
  </div>
  <button id="like">Like</button>
  <iframe id="live-chat"></iframe>
  <div style="height: 3000px">Lots of comments</div>
  <div id="comment-box" contenteditable="true"></div>
  <button id="comment-like">Like the comment</button>
  <ytd-popup-container>
    <tp-yt-iron-dropdown>
      <button id="menu-item">Save to Watch later</button>
    </tp-yt-iron-dropdown>
  </ytd-popup-container>
''';
