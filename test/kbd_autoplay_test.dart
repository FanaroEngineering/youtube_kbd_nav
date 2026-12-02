import 'dart:async' show Future;

import 'package:test/test.dart' show addTearDown, expect, isNull, test;
import 'package:web/web.dart'
    show Element, Event, HTMLElement, HTMLVideoElement, document, window;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Kbd;

import 'utils.dart';

/// `Kbd` with autoplay turned off for the videos that get opened. In its own
/// file, so that this `Kbd` doesn't share the test page with the other tests'
/// `Kbd`s.
void main() {
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  void press(String key, {bool ctrl = false}) =>
      (document.activeElement ?? document.body!).dispatchEvent(
        keyDown(key, ctrl: ctrl),
      );

  /// Like YouTube's own navigations, which don't reload the page.
  Future<void> navigateTo(String url) async {
    window.history.pushState(null, '', url);
    window.dispatchEvent(Event('yt-navigate-finish'));
    await settle();
  }

  test('Autoplay when opening videos, with its button and setting', () async {
    final String testPageUrl = window.location.href;
    window.history.pushState(null, '', '/watch?v=first');
    addTearDown(() => window.history.replaceState(null, '', testPageUrl));
    mount(videoPlayerHtml);
    final HTMLVideoElement video =
        find('#movie_player video') as HTMLVideoElement;
    final FakeSettingStorage<bool> autoplay = FakeSettingStorage<bool>(false);
    Element? button() => document.querySelector('#youtube-kbd-nav-autoplay');
    String? label() => button()?.getAttribute('aria-label');

    Kbd(autoplayStorage: autoplay);
    await settle();
    expect(label(), 'Autoplay when opening videos is off');

    startPlaying(video);
    expect(video.paused, true, reason: 'the first page');

    await navigateTo('/watch?v=second');
    startPlaying(video);
    expect(video.paused, true, reason: 'a video opened afterwards');

    // The button saves the setting, which YouTube's other tabs pick up.
    (button()! as HTMLElement).click();
    expect(autoplay.stored, true);
    expect(label(), 'Autoplay when opening videos is on');
    await navigateTo('/watch?v=third');
    startPlaying(video);
    expect(video.paused, false, reason: 'autoplay is back on');

    // E.g. from the options page.
    autoplay.changeTo(false);
    expect(label(), 'Autoplay when opening videos is off');

    // Turning the extension off leaves YouTube as it is.
    press('/', ctrl: true);
    expect(button(), isNull);
    await navigateTo('/watch?v=fourth');
    video.pause();
    startPlaying(video);
    expect(video.paused, false, reason: 'the extension is off');

    press('/', ctrl: true);
    expect(label(), 'Autoplay when opening videos is off');
    expect(video.paused, false, reason: "turning it on doesn't pause");
  });
}
