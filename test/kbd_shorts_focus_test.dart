import 'dart:async' show Future;

import 'package:test/test.dart' show addTearDown, expect, test;
import 'package:web/web.dart'
    show
        HTMLElement,
        HTMLVideoElement,
        KeyboardEvent,
        MouseEvent,
        MouseEventInit,
        document,
        window;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Kbd;

import 'utils.dart';

/// `Kbd` keeping the focus on the Short's player. In its own file, so that
/// this `Kbd` doesn't share the test page with the other tests' `Kbd`s.
void main() {
  const String focused = '2px solid rgb(255, 0, 51)',
      unfocused = '2px solid rgb(72, 61, 139)';

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  void press(String key) =>
      (document.activeElement ?? document.body!).dispatchEvent(keyDown(key));

  /// Like the mouse would.
  Future<void> clickOn(String selectors) async {
    (find(selectors) as HTMLElement)
      ..focus()
      ..dispatchEvent(
        MouseEvent(
          'click',
          MouseEventInit(bubbles: true, cancelable: true, detail: 1),
        ),
      );
    await settle();
  }

  test("The Short's player keeps the focus, shown at its top", () async {
    // Makes `Kbd` think it's on a Short.
    final String testPageUrl = window.location.href;
    window.history.pushState(null, '', '/shorts/short');
    addTearDown(() => window.history.replaceState(null, '', testPageUrl));
    mount('''
      <ytd-reel-video-renderer-cow>
        <!-- Like YouTube's, which clips the player. -->
        <div id="player-container" style="height: 300px; overflow: hidden">
          <!-- Partly hides the player, which would get scrolled into view. -->
          <div style="height: 100px"></div>
          <!-- Muted, which browsers let play without the user doing anything. -->
          <div id="shorts-player" tabindex="-1" style="height: 100%">
            <video muted></video>
          </div>
        </div>
        <div id="progress-bar" role="slider" tabindex="0"></div>
        <reel-action-bar-view-model>
          <like-button-view-model><button id="like">Like</button></like-button-view-model>
        </reel-action-bar-view-model>
      </ytd-reel-video-renderer-cow>
    ''');
    final HTMLElement shortsPlayer = find('#shorts-player') as HTMLElement;
    final HTMLVideoElement short =
        find('#shorts-player video') as HTMLVideoElement;

    // With the player's decoration turned on, which it isn't by default.
    Kbd(playerDecorationStorage: FakeSettingStorage<bool>(true));
    expect(document.activeElement, shortsPlayer, reason: 'focused on start');
    // Once the setting is loaded.
    await Future<void>.delayed(Duration.zero);
    expect(shortsPlayer.style.borderTop, focused);

    for (final String selectors in <String>['#like', '#progress-bar']) {
      await clickOn(selectors);
      expect(
        document.activeElement,
        shortsPlayer,
        reason: 'back after clicking on $selectors',
      );
    }

    // Space only plays and pauses the Short: not, e.g., scrolling down to the
    // next one too.
    final KeyboardEvent space = keyDown(' ');
    shortsPlayer.dispatchEvent(space);
    expect(short.paused, false);
    expect(space.defaultPrevented, true);

    press('\\');
    expect(document.activeElement == shortsPlayer, false, reason: 'released');
    await settle();
    expect(shortsPlayer.style.borderTop, unfocused);
    await clickOn('#like');
    expect(document.activeElement, find('#like'), reason: 'stays released');

    press('\\');
    expect(document.activeElement, shortsPlayer, reason: 'focused again');
    expect(shortsPlayer.style.borderTop, focused);
    expect(
      find('#player-container').scrollTop,
      0,
      reason: 'scrolled to show the player whole, hiding the decoration',
    );
  });
}
