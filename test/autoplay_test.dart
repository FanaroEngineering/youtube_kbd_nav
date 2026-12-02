import 'dart:async' show Future;
import 'dart:js_interop' show JSPromiseToFuture, StringToJSString;

import 'package:test/test.dart'
    show
        equals,
        everyElement,
        expect,
        group,
        hasLength,
        isNotNull,
        isNull,
        setUp,
        tearDown,
        test;
import 'package:web/web.dart'
    show
        CSSStyleDeclaration,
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
  const String videoPage = 'https://www.youtube.com/watch?v=',
      shortsPage = 'https://www.youtube.com/shorts/';

  /// A bit more than how long YouTube can still start the video again, once
  /// it's done opening the page.
  const Duration openingTime = Duration(milliseconds: 1100);

  late HTMLVideoElement video;
  late List<bool> toggles;
  late Autoplay autoplay;

  /// Lets the button's observer see YouTube's changes to the page.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    mount(videoPlayerHtml);
    video = find('#movie_player video') as HTMLVideoElement;
    toggles = <bool>[];
    autoplay = Autoplay(onToggle: toggles.add)..listen();
  });

  // The document outlives each test, and so do the listeners of its
  // `Autoplay`, which pressing a key leaves alone.
  tearDown(() {
    document.dispatchEvent(keyDown('Shift'));
    autoplay.removeButton();
  });

  group('Pausing |', () {
    test('Videos play by themselves while autoplay is on', () {
      autoplay.pageOpening('${videoPage}a');
      startPlaying(video);

      expect(video.paused, false);
    });

    test(
      'With it off, an opened video is paused each time it starts by '
      "itself while YouTube's opening it, and only once afterwards",
      () async {
        autoplay
          ..isOn = false
          ..pageOpening('${videoPage}a');
        startPlaying(video);
        expect(video.paused, true);

        // E.g. a Short opened from another page, which YouTube starts again.
        autoplay.pageOpened('${videoPage}a');
        startPlaying(video, loads: false);
        expect(video.paused, true, reason: 'started again by YouTube');

        await Future<void>.delayed(openingTime);
        startPlaying(video, loads: false);
        expect(video.paused, false, reason: 'e.g. with the media keys');
      },
    );

    test("A video that only starts once YouTube's done opening its page is "
        'paused once', () async {
      // E.g. a video page, which YouTube's done opening before its video
      // loads.
      autoplay
        ..isOn = false
        ..pageOpened('${videoPage}a');
      await Future<void>.delayed(openingTime);
      startPlaying(video);
      expect(video.paused, true);

      startPlaying(video, loads: false);
      expect(video.paused, false);
    });

    test("Opening the next page right away doesn't cut its opening "
        'short', () async {
      autoplay
        ..isOn = false
        ..pageOpened('${shortsPage}a')
        ..pageOpening('${shortsPage}b');
      await Future<void>.delayed(openingTime);

      mount(shortsPlayerHtml);
      final HTMLVideoElement short =
          find('#shorts-player video') as HTMLVideoElement;
      startPlaying(short);
      startPlaying(short, loads: false);
      expect(short.paused, true, reason: 'still being opened');
    });

    test("YouTube's events for the same page don't count as opening it "
        'again', () {
      autoplay
        ..isOn = false
        ..pageOpening('${videoPage}a');
      startPlaying(video);
      document.body!.dispatchEvent(keyDown('k'));
      startPlaying(video, loads: false);

      autoplay
        ..pageOpening('${videoPage}a&t=42s')
        ..pageOpened('${videoPage}a');
      video.pause();
      startPlaying(video);
      expect(video.paused, false);

      autoplay
        ..pageOpening('https://www.youtube.com/')
        ..pageOpening('${videoPage}a');
      startPlaying(video);
      expect(video.paused, true, reason: 'opened again, from another page');
    });

    test('Only once the player loads the video opened, rather than one that '
        'was already playing', () {
      autoplay
        ..isOn = false
        ..pageOpening('${videoPage}a');
      // E.g. the miniplayer's, once it's expanded, after buffering.
      startPlaying(video, loads: false);
      expect(video.paused, false);

      startPlaying(video);
      expect(video.paused, true);
    });

    test('What plays once the user does something is theirs', () {
      autoplay.isOn = false;

      autoplay.pageOpening('${videoPage}a');
      document.body!.dispatchEvent(keyDown('k'));
      startPlaying(video);
      expect(video.paused, false, reason: 'after a key');

      autoplay.pageOpening('${videoPage}b');
      find('.ytp-subtitles-button').dispatchEvent(
        PointerEvent('pointerdown', PointerEventInit(bubbles: true)),
      );
      startPlaying(video);
      expect(video.paused, false, reason: 'after a click');
    });

    test("YouTube's own Autoplay still plays the next video", () {
      autoplay
        ..isOn = false
        ..pageOpening('${videoPage}a');
      startPlaying(video);

      video.dispatchEvent(Event('ended'));
      autoplay.pageOpening('${videoPage}b');
      startPlaying(video);
      expect(video.paused, false, reason: 'opened by YouTube');

      video.dispatchEvent(Event('ended'));
      find('.ytp-subtitles-button').dispatchEvent(
        PointerEvent('pointerdown', PointerEventInit(bubbles: true)),
      );
      autoplay.pageOpening('${videoPage}c');
      startPlaying(video);
      expect(video.paused, true, reason: 'opened by the user');
    });

    test("Only the player's video, and only on video pages and Shorts", () {
      final HTMLVideoElement preview =
          (mount('<video id="preview" muted></video>').firstElementChild!
              as HTMLVideoElement);
      autoplay
        ..isOn = false
        ..pageOpening('https://www.youtube.com/');
      startPlaying(video);
      expect(video.paused, false, reason: 'not a video page');

      autoplay.pageOpening('${videoPage}a');
      startPlaying(preview);
      expect(preview.paused, false, reason: "e.g. a thumbnail's preview");
      startPlaying(video);
      expect(video.paused, true);
    });

    test("On Shorts, the Shorts' player's video", () {
      mount(shortsPlayerHtml);
      final HTMLVideoElement short =
          find('#shorts-player video') as HTMLVideoElement;
      video.pause();

      autoplay
        ..isOn = false
        ..pageOpening('${shortsPage}a');
      startPlaying(video);
      expect(video.paused, false, reason: "the video pages' player");
      startPlaying(short);
      expect(short.paused, true);

      short.play();
      autoplay.pageOpening('${videoPage}a');
      startPlaying(short);
      expect(short.paused, false, reason: 'on a video page');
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
        ..pageOpening('${videoPage}a');
      expect(video.paused, false);

      autoplay.pageOpening('${videoPage}b', isFirstPage: true);
      expect(video.paused, true);
    });
  });

  group('The button |', () {
    Element? button() => document.querySelector('#youtube-kbd-nav-autoplay');

    String? label() => button()?.getAttribute('aria-label');

    int buttons() =>
        document.querySelectorAll('#youtube-kbd-nav-autoplay').length;

    bool isCrossedOut() =>
        button()!.querySelector('.crossed-out')!.getAttribute('visibility') !=
        'hidden';

    test("In the player, right before YouTube's own Autoplay", () {
      autoplay.showButton('${videoPage}a');

      expect(button()!.nextElementSibling, find('.ytp-autonav-toggle'));
      expect(button()!.className, 'ytp-button');
      expect(label(), 'Autoplay when opening videos is on');
      expect(isCrossedOut(), false);
    });

    test('Turns autoplay off, and back on', () {
      autoplay.showButton('${videoPage}a');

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
        ..showButton('${videoPage}a')
        ..showButton('${videoPage}a')
        ..isOn = false;

      expect(buttons(), 1);
      expect(label(), 'Autoplay when opening videos is off');
      expect(toggles, equals(<bool>[]));

      autoplay.removeButton();
      expect(button(), isNull);
    });

    test("First among the player's buttons, without YouTube's Autoplay", () {
      find('.ytp-autonav-toggle').remove();

      autoplay.showButton('${videoPage}a');

      expect(find('.ytp-right-controls-left').firstElementChild, button());
    });

    test("On Shorts, first among the Short's buttons on the right, looking "
        "like YouTube's", () {
      mount(shortsPlayerHtml);

      autoplay.showButton('${shortsPage}a');

      expect(find('#right-controls').firstElementChild, button());
      expect(buttons(), 1);
      expect(button()!.className, 'yt-button yt-button-overlay');
      final CSSStyleDeclaration style = (button()! as HTMLElement).style;
      // The Shorts' controls let clicks through to the video otherwise.
      expect(style.pointerEvents, 'auto');
      expect(
        style.backgroundColor,
        'transparent',
        reason: 'like its neighbors',
      );

      button()!.dispatchEvent(PointerEvent('pointerenter'));
      expect(style.backgroundColor, 'rgba(255, 255, 255, 0.1)');
      button()!.dispatchEvent(PointerEvent('pointerleave'));
      expect(style.backgroundColor, 'transparent');
    });

    test('Crossed out, with a gap around the line, while autoplay is off', () {
      autoplay
        ..showButton('${videoPage}a')
        ..isOn = false;
      final List<Element> crossedOut = <Element>[
        for (
          int i = 0;
          i < button()!.querySelectorAll('.crossed-out').length;
          i++
        )
          button()!.querySelectorAll('.crossed-out').item(i)! as Element,
      ];

      expect(crossedOut, hasLength(2), reason: 'the line, and its gap');
      expect(
        crossedOut.map((Element line) => line.getAttribute('visibility')),
        everyElement(isNull),
      );

      autoplay.isOn = true;
      expect(
        crossedOut.map((Element line) => line.getAttribute('visibility')),
        everyElement('hidden'),
      );
    });

    test('Put back when YouTube renders the controls again, e.g. for the '
        'next Short', () async {
      mount(shortsPlayerHtml);
      autoplay
        ..isOn = false
        ..showButton('${shortsPage}a');
      final Element container = find('.player-controls');

      container.innerHTML = ''.toJS;
      await settle();
      expect(button(), isNull);

      container.innerHTML =
          '<ytd-shorts-player-controls><div id="right-controls">'
                  '<button class="yt-button">Full screen</button>'
                  '</div></ytd-shorts-player-controls>'
              .toJS;
      await settle();
      expect(find('#right-controls').firstElementChild, button());
      expect(label(), 'Autoplay when opening videos is off');
    });

    test('Moves between the players, until removed', () async {
      autoplay
        ..showButton('${videoPage}a')
        ..showButton('${shortsPage}a');
      expect(button(), isNull, reason: "the Short's controls aren't there yet");

      mount(shortsPlayerHtml);
      await settle();
      expect(button()!.closest('ytd-shorts-player-controls'), isNotNull);

      autoplay.showButton('${videoPage}b');
      expect(button()!.closest('#movie_player'), isNotNull);
      expect(buttons(), 1);
      expect(button()!.className, 'ytp-button');
      expect((button()! as HTMLElement).style.pointerEvents, '');
      expect((button()! as HTMLElement).style.backgroundColor, '');
      button()!.dispatchEvent(PointerEvent('pointerenter'));
      expect(
        (button()! as HTMLElement).style.backgroundColor,
        '',
        reason: "the video pages' player shows its own circle",
      );

      autoplay.removeButton();
      find('.ytp-right-controls-left').appendChild(document.createElement('b'));
      await settle();
      expect(button(), isNull, reason: 'no longer put back');
    });
  });
}
