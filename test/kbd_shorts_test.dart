import 'package:test/test.dart' show addTearDown, expect, test;
import 'package:web/web.dart'
    show HTMLInputElement, HTMLVideoElement, document, window;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Kbd;

import 'utils.dart';

/// `Kbd` on Shorts. In its own file, so that this `Kbd` doesn't share the test
/// page with the other tests' `Kbd`s.
void main() {
  test('Space plays and pauses Shorts, and the shortcuts reach them', () {
    mount('''
      <ytd-reel-video-renderer>
        <div id="shorts-player"><video muted></video></div>
        <reel-action-bar-view-model>
          <like-button-view-model><button>Like</button></like-button-view-model>
        </reel-action-bar-view-model>
      </ytd-reel-video-renderer>
      <input>
    ''');
    final HTMLVideoElement short =
        find('#shorts-player video') as HTMLVideoElement;
    final int Function() likes = countClicks(
      find('like-button-view-model button'),
    );
    Kbd();

    document.body!
      ..dispatchEvent(keyDown(' '))
      ..dispatchEvent(keyDown('V', shift: true));
    expect(short.paused, true, reason: 'not on Shorts yet');
    expect(likes(), 0, reason: 'not on Shorts yet');

    // Makes `Kbd` think it's on a Short.
    final String testPageUrl = window.location.href;
    window.history.pushState(null, '', '/shorts/short');
    addTearDown(() => window.history.replaceState(null, '', testPageUrl));

    document.body!.dispatchEvent(keyDown(' '));
    expect(short.paused, false);

    document.body!.dispatchEvent(keyDown(' '));
    expect(short.paused, true);

    document.body!.dispatchEvent(keyDown('V', shift: true));
    expect(likes(), 1);

    // Spaces typed in a text field stay spaces.
    final HTMLInputElement input = find('input') as HTMLInputElement..focus();
    input.dispatchEvent(keyDown(' '));
    expect(short.paused, true);
  });
}
