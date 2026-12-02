import 'dart:async' show Future;

import 'package:test/test.dart' show expect, test;
import 'package:web/web.dart' show Element, HTMLElement, document;
import 'package:youtube_kbd_nav/src/utils/dom.dart';
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart'
    show Command, Kbd, Keymap, Shortcut;

import 'utils.dart';

/// `Kbd` with customized shortcuts. In its own file, so that this `Kbd`
/// doesn't share the test page with the other tests' `Kbd`s.
void main() {
  List<String> highlightedLinks() => <String>[
    for (final Element thumbnail in document.queryAll('ytd-rich-item-renderer'))
      if ((thumbnail as HTMLElement).style.outline.isNotEmpty)
        thumbnail.querySelector('a')!.getAttribute('href')!,
  ];

  void press(String key, {bool ctrl = false, bool meta = false}) =>
      document.body!.dispatchEvent(
        keyDown(key, ctrl: ctrl, shift: key != key.toLowerCase(), meta: meta),
      );

  test('Customized shortcuts, and their changes', () async {
    mount(pageHtml);
    final FakeShortcutStorage storage = FakeShortcutStorage(
      Keymap.defaults()
          .withShortcut(Command.nextThumbnail, const Shortcut('j', alt: true))
          .withShortcut(Command.previousThumbnail, null),
    );

    Kbd(storage: storage);
    // Lets the shortcuts load.
    await Future<void>.delayed(Duration.zero);

    press('Z');
    expect(highlightedLinks(), <String>[], reason: 'Shift + Z was replaced');

    document.body!.dispatchEvent(keyDown('j', alt: true));
    expect(highlightedLinks(), <String>['/watch?v=first']);

    press('X');
    expect(highlightedLinks(), <String>[
      '/watch?v=first',
    ], reason: 'Shift + X was turned off');

    // E.g. from the options page, while YouTube is open.
    storage.changeTo(
      Keymap.defaults().withShortcut(
        Command.nextThumbnail,
        const Shortcut('p'),
      ),
    );
    press('p');
    expect(highlightedLinks(), <String>['/watch?v=second']);
    press('X');
    expect(highlightedLinks(), <String>[
      '/watch?v=first',
    ], reason: 'Shift + X is back');

    // Extra modifiers don't trigger shortcuts anymore, e.g. Ctrl + Shift + X.
    press('X', ctrl: true);
    expect(highlightedLinks(), <String>['/watch?v=first']);
  });
}

const String pageHtml = '''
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
