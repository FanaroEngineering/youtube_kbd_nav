import 'package:test/test.dart' show expect, test;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Playlist;

import 'utils.dart';

void main() {
  test('Plays the playlist through the header that\'s on screen', () {
    mount(playlistPageHtml);
    final int Function() hiddenHeaderClicks = countClicks(
      find('#hidden-header a'),
    );
    final int Function() visibleHeaderClicks = countClicks(
      find('#visible-header a'),
    );

    Playlist().playAll();

    expect(hiddenHeaderClicks(), 0);
    expect(visibleHeaderClicks(), 1);
  });

  test('Falls back to the older playlist header', () {
    mount('''
      <ytd-thumbnail-overlay-side-panel-renderer>
        Play all
      </ytd-thumbnail-overlay-side-panel-renderer>
    ''');
    final int Function() clicks = countClicks(
      find('ytd-thumbnail-overlay-side-panel-renderer'),
    );

    Playlist().playAll();

    expect(clicks(), 1);
  });
}

const String playlistPageHtml = '''
  <ytd-page-manager>
    <ytd-browse page-subtype="playlist">
      <yt-page-header-view-model id="hidden-header" hidden>
        <a href="/watch?v=first&list=WL" aria-label="Play all">Play all</a>
      </yt-page-header-view-model>
      <yt-page-header-view-model id="visible-header">
        <a href="/watch?v=first&list=WL" aria-label="Play all">Play all</a>
      </yt-page-header-view-model>
    </ytd-browse>
  </ytd-page-manager>
''';
