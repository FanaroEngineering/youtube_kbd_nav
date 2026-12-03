import 'dart:async' show Future;

import 'package:test/test.dart' show addTearDown, expect, test;
import 'package:web/web.dart' show HTMLElement, document, window;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Kbd;

import 'utils.dart';

/// `Kbd` with the players' decoration, which is off by default. In its own
/// file, so that this `Kbd` doesn't share the test page with the other tests'
/// `Kbd`s.
void main() {
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  void press(String key) =>
      (document.activeElement ?? document.body!).dispatchEvent(keyDown(key));

  test(
    "The players' decoration, off by default, turned on and back off",
    () async {
      // Makes `Kbd` think it's on a video page.
      final String testPageUrl = window.location.href;
      window.history.pushState(null, '', '/watch?v=video');
      addTearDown(() => window.history.replaceState(null, '', testPageUrl));
      mount('''
      <div id="movie_player" tabindex="-1"><video></video></div>
      <!-- The Shorts' page, which YouTube keeps in the background. -->
      <ytd-reel-video-renderer>
        <div id="shorts-player" tabindex="-1" style="height: 100px"><video></video></div>
      </ytd-reel-video-renderer>
    ''');
      final HTMLElement video = find('#movie_player') as HTMLElement;
      final HTMLElement short = find('#shorts-player') as HTMLElement;
      // As when nothing is stored.
      final FakeSettingStorage<bool> decoration = FakeSettingStorage<bool>(
        false,
      );

      Kbd(playerDecorationStorage: decoration);
      expect(
        video.style.borderBottom,
        '',
        reason: 'not even until it is loaded',
      );
      await settle();
      expect(document.activeElement, video, reason: 'still keeps the focus');
      expect(video.style.borderBottom, '');

      // Nor once the focus is released.
      press(r'\');
      await settle();
      expect(document.activeElement == video, false);
      expect(video.style.borderBottom, '');

      // Turned on, e.g. from the options page.
      decoration.changeTo(true);
      expect(video.style.borderBottom, '0.5px solid rgb(72, 61, 139)');
      press(r'\');
      await settle();
      expect(video.style.borderBottom, '0.5px solid rgb(255, 0, 51)');

      // And off again, also on the Shorts' player.
      decoration.changeTo(false);
      expect(video.style.borderBottom, '');
      expect(video.style.borderWidth, '');
      expect(short.getAttribute('style'), 'height: 100px;');
    },
  );
}
