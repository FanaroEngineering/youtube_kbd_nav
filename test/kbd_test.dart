import 'dart:async' show Future;

import 'package:test/test.dart' show endsWith, expect, isNotNull, isNull, test;
import 'package:web/web.dart'
    show
        Element,
        EventTarget,
        HTMLElement,
        HTMLImageElement,
        HTMLInputElement,
        document;
import 'package:youtube_kbd_nav/src/utils/dom.dart';
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Kbd;

import 'utils.dart';

/// The test page isn't on YouTube, so `Kbd` treats it like YouTube's home page.
void main() {
  void press(String key, {bool ctrl = false, EventTarget? on}) =>
      (on ?? document.body!).dispatchEvent(
        keyDown(key, ctrl: ctrl, shift: key != key.toLowerCase()),
      );

  List<String> highlightedLinks() => <String>[
    for (final Element thumbnail in document.queryAll('ytd-rich-item-renderer'))
      if ((thumbnail as HTMLElement).style.outline.isNotEmpty)
        thumbnail.querySelector('a')!.getAttribute('href')!,
  ];

  Element? logo() => document.querySelector('#youtube-kbd-nav-logo');
  Element? shortsButtonsGap() =>
      document.querySelector('#youtube-kbd-nav-shorts-buttons-gap');

  test('Shortcuts, typing and the global switch', () async {
    mount(pageHtml);
    Kbd();

    // The logo is inserted next to YouTube's once the top bar exists.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(logo(), isNotNull);
    expect((logo()! as HTMLImageElement).src, endsWith('/favicon.svg'));
    expect(shortsButtonsGap(), isNotNull);

    press('z');
    expect(highlightedLinks(), <String>[], reason: 'Shift + Z');

    press('Z');
    press('Z');
    expect(highlightedLinks(), <String>['/watch?v=second']);

    press('X');
    expect(highlightedLinks(), <String>['/watch?v=first']);

    // Typing in an input doesn't trigger the shortcuts.
    final HTMLInputElement input = find('input') as HTMLInputElement..focus();
    press('Z', on: input);
    expect(highlightedLinks(), <String>['/watch?v=first']);
    input.blur();

    // Turning the extension off removes its logo, highlights and the Shorts'
    // buttons' gap, and disables the shortcuts.
    press('/', ctrl: true);
    expect(logo(), isNull);
    expect(shortsButtonsGap(), isNull);
    expect(highlightedLinks(), <String>[]);
    press('Z');
    expect(highlightedLinks(), <String>[]);

    press('/', ctrl: true);
    expect(logo(), isNotNull);
    expect(shortsButtonsGap(), isNotNull);
    press('Z');
    expect(highlightedLinks(), <String>['/watch?v=first']);
  });
}

const String pageHtml = '''
  <ytd-masthead>
    <div id="start"></div>
    <div id="center"><input name="search_query"></div>
  </ytd-masthead>
  <ytd-page-manager>
    <ytd-browse page-subtype="home">
      <ytd-rich-item-renderer>
        <yt-lockup-view-model><a href="/watch?v=first">First</a></yt-lockup-view-model>
      </ytd-rich-item-renderer>
      <ytd-rich-item-renderer>
        <yt-lockup-view-model><a href="/watch?v=second">Second</a></yt-lockup-view-model>
      </ytd-rich-item-renderer>
    </ytd-browse>
  </ytd-page-manager>
''';
