import 'dart:async' show Future;

import 'package:test/test.dart' show addTearDown, expect, test;
import 'package:web/web.dart'
    show HTMLElement, KeyboardEvent, KeyboardEventInit, document, window;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Kbd;

import 'utils.dart';

/// `Kbd` on a video page. In its own file, so that this `Kbd` doesn't share
/// the test page with the other test's `Kbd`.
void main() {
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  void press(String key) =>
      (document.activeElement ?? document.body!).dispatchEvent(
        KeyboardEvent('keydown', KeyboardEventInit(key: key, bubbles: true)),
      );

  Future<void> clickOnLike() async {
    (find('#like') as HTMLElement)
      ..focus()
      ..click();
    await settle();
  }

  test('The player keeps the focus, unless released with \\', () async {
    // Makes `Kbd` think it's on a video page.
    final String testPageUrl = window.location.href;
    window.history.pushState(null, '', '/watch?v=video');
    addTearDown(() => window.history.replaceState(null, '', testPageUrl));
    mount('''
      <div id="movie_player" tabindex="-1"><video></video></div>
      <button id="like">Like</button>
    ''');
    final HTMLElement playerDiv = find('#movie_player') as HTMLElement;

    Kbd();
    expect(document.activeElement, playerDiv, reason: 'focused on start');

    await clickOnLike();
    expect(document.activeElement, playerDiv, reason: 'back after a click');

    press('\\');
    expect(document.activeElement == playerDiv, false, reason: 'released');
    await clickOnLike();
    expect(document.activeElement, find('#like'), reason: 'stays released');

    press('\\');
    expect(document.activeElement, playerDiv, reason: 'focused again');
    await clickOnLike();
    expect(document.activeElement, playerDiv, reason: 'locked again');
  });
}
