import 'dart:js_interop' show JSPromiseToFuture;

import 'package:test/test.dart'
    show equals, expect, group, isNull, setUp, tearDown, test;
import 'package:web/web.dart'
    show
        CanvasRenderingContext2D,
        Element,
        Event,
        HTMLCanvasElement,
        HTMLElement,
        HTMLVideoElement,
        PointerEvent,
        PointerEventInit,
        document;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Autoplay;

import 'utils.dart';

void main() {
  const String videoPage = 'https://www.youtube.com/watch?v=';

  late HTMLVideoElement video;
  late List<bool> toggles;
  late Autoplay autoplay;

  setUp(() {
    mount(videoPlayerHtml);
    video = find('#movie_player video') as HTMLVideoElement;
    toggles = <bool>[];
    autoplay = Autoplay(onToggle: toggles.add)..listen();
  });

  // The document outlives each test, and so do the listeners of its
  // `Autoplay`, which pressing a key leaves alone.
  tearDown(() => document.dispatchEvent(keyDown('Shift')));

  group('Pausing |', () {
    test('Videos play by themselves while autoplay is on', () {
      autoplay.pageOpened('${videoPage}a');
      startPlaying(video);

      expect(video.paused, false);
    });

    test('With it off, an opened video is paused once it starts by itself, '
        'and only then', () {
      autoplay
        ..isOn = false
        ..pageOpened('${videoPage}a');
      startPlaying(video);
      expect(video.paused, true);

      startPlaying(video);
      expect(video.paused, false);
    });

    test("YouTube's events for the same page don't count as opening it "
        'again', () {
      autoplay
        ..isOn = false
        ..pageOpened('${videoPage}a');
      startPlaying(video);
      startPlaying(video);

      autoplay.pageOpened('${videoPage}a');
      video.pause();
      startPlaying(video);
      expect(video.paused, false);

      autoplay
        ..pageOpened('https://www.youtube.com/')
        ..pageOpened('${videoPage}a');
      startPlaying(video);
      expect(video.paused, true, reason: 'opened again, from another page');
    });

    test('What plays once the user does something is theirs', () {
      autoplay.isOn = false;

      autoplay.pageOpened('${videoPage}a');
      document.body!.dispatchEvent(keyDown('k'));
      startPlaying(video);
      expect(video.paused, false, reason: 'after a key');

      autoplay.pageOpened('${videoPage}b');
      find('.ytp-subtitles-button').dispatchEvent(
        PointerEvent('pointerdown', PointerEventInit(bubbles: true)),
      );
      startPlaying(video);
      expect(video.paused, false, reason: 'after a click');
    });

    test("YouTube's own Autoplay still plays the next video", () {
      autoplay
        ..isOn = false
        ..pageOpened('${videoPage}a');
      startPlaying(video);

      video.dispatchEvent(Event('ended'));
      autoplay.pageOpened('${videoPage}b');
      startPlaying(video);
      expect(video.paused, false, reason: 'opened by YouTube');

      video.dispatchEvent(Event('ended'));
      find('.ytp-subtitles-button').dispatchEvent(
        PointerEvent('pointerdown', PointerEventInit(bubbles: true)),
      );
      autoplay.pageOpened('${videoPage}c');
      startPlaying(video);
      expect(video.paused, true, reason: 'opened by the user');
    });

    test("Only the player's video, and only on video pages", () {
      final HTMLVideoElement preview =
          (mount('<video id="preview" muted></video>').firstElementChild!
              as HTMLVideoElement);
      autoplay
        ..isOn = false
        ..pageOpened('https://www.youtube.com/');
      startPlaying(video);
      expect(video.paused, false, reason: 'not a video page');

      autoplay.pageOpened('${videoPage}a');
      startPlaying(preview);
      expect(preview.paused, false, reason: "e.g. a thumbnail's preview");
      startPlaying(video);
      expect(video.paused, true);
    });

    test('On the first page, a video that already started gets paused right '
        'away', () async {
      final HTMLCanvasElement canvas = HTMLCanvasElement()
        ..width = 2
        ..height = 2;
      (canvas.getContext('2d')! as CanvasRenderingContext2D).fillRect(
        0,
        0,
        2,
        2,
      );
      video.srcObject = canvas.captureStream();
      await video.play().toDart;

      // On YouTube's own navigations, the player still has the previous
      // video for a moment.
      autoplay
        ..isOn = false
        ..pageOpened('${videoPage}a');
      expect(video.paused, false);

      autoplay.pageOpened('${videoPage}b', isFirstPage: true);
      expect(video.paused, true);
    });
  });

  group('The button |', () {
    Element? button() => document.querySelector('#youtube-kbd-nav-autoplay');

    String? label() => button()?.getAttribute('aria-label');

    bool isCrossedOut() =>
        button()!.querySelector('.crossed-out')!.getAttribute('visibility') !=
        'hidden';

    test("In the player, next to YouTube's own Autoplay", () {
      autoplay.showButton();

      expect(button()!.previousElementSibling, find('.ytp-autonav-toggle'));
      expect(label(), 'Autoplay when opening videos is on');
      expect(isCrossedOut(), false);
    });

    test('Turns autoplay off, and back on', () {
      autoplay.showButton();

      (button()! as HTMLElement).click();
      expect(autoplay.isOn, false);
      expect(label(), 'Autoplay when opening videos is off');
      expect(isCrossedOut(), true);

      (button()! as HTMLElement).click();
      expect(autoplay.isOn, true);
      expect(toggles, equals(<bool>[false, true]));
    });

    test('Added once, and follows changes made elsewhere', () {
      autoplay
        ..showButton()
        ..showButton()
        ..isOn = false;

      expect(document.querySelectorAll('#youtube-kbd-nav-autoplay').length, 1);
      expect(label(), 'Autoplay when opening videos is off');
      expect(toggles, equals(<bool>[]));

      autoplay.removeButton();
      expect(button(), isNull);
    });

    test("First among the player's buttons, without YouTube's Autoplay", () {
      find('.ytp-autonav-toggle').remove();

      autoplay.showButton();

      expect(find('.ytp-right-controls-left').firstElementChild, button());
    });
  });
}
