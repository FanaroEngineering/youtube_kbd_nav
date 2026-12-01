import 'dart:async' show Future;
import 'dart:js_interop'
    show
        FunctionToJSExportedDartFunction,
        JSArray,
        JSString,
        ListToJSArray,
        StringToJSString;

import 'package:test/test.dart'
    show addTearDown, contains, expect, group, isNot, setUp, test;
import 'package:web/web.dart'
    show
        HTMLElement,
        MouseEvent,
        MouseEventInit,
        MutationObserver,
        MutationObserverInit,
        MutationRecord,
        document,
        window;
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

  /// Focuses on and clicks [selectors], like the mouse would, or like the
  /// keyboard would (e.g. <kbd>Enter</kbd> on a button) if [byKeyboard].
  Future<void> clickOn(String selectors, {bool byKeyboard = false}) async {
    element(selectors)
      ..focus()
      ..dispatchEvent(
        MouseEvent(
          'click',
          MouseEventInit(
            bubbles: true,
            cancelable: true,
            detail: byKeyboard ? 0 : 1,
          ),
        ),
      );
    await settle();
  }

  /// Hides [player] for a moment, like YouTube does while moving to the next
  /// Short, which also takes the focus away from it.
  Future<void> hideForAMoment(HTMLElement player) async {
    player
      ..style.visibility = 'hidden'
      ..blur();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(document.activeElement == player, false, reason: 'still hidden');

    player.style.visibility = '';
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

    test('after clicking on the player\'s controls', () async {
      await clickOn('#progress-bar');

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

    test('once the player\'s settings are closed', () async {
      await clickOn('#quality');
      expect(document.activeElement, find('#quality'));

      element('.ytp-settings-menu').style.display = 'none';
      await clickOn('#quality');

      expect(document.activeElement, playerDiv);
    });

    test('once the player is shown again', () async {
      await hideForAMoment(playerDiv);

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
      '#menu-item',
      '#quality',
      '#live-chat',
    ]) {
      test('on $selectors', () async {
        await clickOn(selectors);

        expect(document.activeElement, find(selectors));
      });
    }

    test(
      'on the player\'s controls, when the keyboard moved it there',
      () async {
        element('#settings').focus();
        await settle();
        expect(document.activeElement, find('#settings'));

        await clickOn('#settings', byKeyboard: true);
        expect(document.activeElement, find('#settings'));
      },
    );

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

  group('The player\'s decoration |', () {
    late List<String> styles;

    setUp(() {
      Player()
        ..listenForOtherPlayerFocusEvents()
        ..decoratePlayer();
      // Each of the player's styles, including those too short-lived to be
      // seen when checking afterwards.
      styles = <String>[];
      MutationObserver(
        ((JSArray<MutationRecord> _, MutationObserver _) {
          styles.add(playerDiv.style.borderBottom);
        }).toJS,
      ).observe(
        playerDiv,
        MutationObserverInit(
          attributes: true,
          attributeFilter: <JSString>['style'.toJS].toJS,
        ),
      );
    });

    test('Doesn\'t blink when the focus comes back', () async {
      await clickOn('#like');
      await clickOn('#progress-bar');
      playerDiv.blur();
      await settle();

      expect(styles, isNot(contains(unfocusedStyle)));
      expect(playerDiv.style.borderBottom, focusedStyle);
    });

    test("Doesn't blink while the player is hidden for a moment", () async {
      await hideForAMoment(playerDiv);

      expect(styles, isNot(contains(unfocusedStyle)));
      expect(playerDiv.style.borderBottom, focusedStyle);
    });

    test('Shows when the focus stays away', () async {
      await clickOn('#search');

      expect(playerDiv.style.borderBottom, unfocusedStyle);
    });
  });

  group('On Shorts |', () {
    late HTMLElement shortsPlayer;

    setUp(() {
      // Only the Shorts' lock applies.
      isVideoPage = false;
      mount(shortHtml);
      shortsPlayer = element('#shorts-player');
      bool isCurrentTest = true;
      addTearDown(() => isCurrentTest = false);
      PlayerFocusLock(
        player: Player.shorts(),
        isActive: () => isCurrentTest,
      ).listen();
      shortsPlayer.focus();
    });

    test("Gives the focus back after clicking on the Short's controls and "
        'buttons, which are around the player', () async {
      for (final String selectors in <String>[
        '#shorts-progress-bar',
        '#shorts-like',
        '#like',
      ]) {
        await clickOn(selectors);
        expect(document.activeElement, shortsPlayer, reason: selectors);
      }
    });

    test('Leaves it on them when the keyboard moved it there', () async {
      element('#shorts-like').focus();
      await settle();

      expect(document.activeElement, find('#shorts-like'));
    });

    test('Gives it back once the player is shown again, e.g. after moving to '
        'the next Short', () async {
      await hideForAMoment(shortsPlayer);

      expect(document.activeElement, shortsPlayer);
    });
  });
}

const String shortHtml = '''
  <ytd-reel-video-renderer-cow>
    <div id="shorts-player" tabindex="-1"><video></video></div>
    <div id="shorts-progress-bar" role="slider" tabindex="0"></div>
    <reel-action-bar-view-model>
      <like-button-view-model><button id="shorts-like">Like</button></like-button-view-model>
    </reel-action-bar-view-model>
  </ytd-reel-video-renderer-cow>
''';

const String focusedStyle = '0.5px solid rgb(255, 140, 0)',
    unfocusedStyle = '0.5px solid rgb(72, 61, 139)';

const String pageHtml = '''
  <input id="search" name="search_query">
  <div id="movie_player" tabindex="-1">
    <video></video>
    <div id="progress-bar" role="slider" tabindex="0"></div>
    <button id="settings">⚙</button>
    <div class="ytp-popup ytp-settings-menu">
      <div class="ytp-panel-menu" role="menu">
        <div id="quality" class="ytp-menuitem" role="menuitem" tabindex="0">Quality</div>
      </div>
    </div>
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
