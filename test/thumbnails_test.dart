import 'package:test/test.dart'
    show contains, equals, expect, group, isEmpty, isNull, setUp, test;
import 'package:web/web.dart' show Element, HTMLElement, document;
import 'package:youtube_kbd_nav/src/utils/dom.dart';
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart'
    show Cycle, Thumbnails, UrlHandler;

import 'utils.dart';

void main() {
  late Thumbnails thumbnails;

  List<Element> lockups() =>
      document.queryAll('ytd-browse:not([hidden]) ytd-rich-item-renderer');

  Element thumbnailWithLink(String link) => find(
    'ytd-browse:not([hidden]) a[href="$link"]',
  ).closest('ytd-rich-item-renderer')!;

  bool isHighlighted(Element element) =>
      (element as HTMLElement).style.outline == 'red solid' &&
      element.style.outlineOffset == '-1px';

  group('Cycling |', () {
    setUp(() {
      mount(homePageHtml);
      thumbnails = Thumbnails(
        tags: UrlHandler.tags('https://www.youtube.com/'),
      );
    });

    test('Highlights the first thumbnail', () {
      thumbnails += const Cycle();

      expect(isHighlighted(thumbnailWithLink('/watch?v=first')), true);
      expect(thumbnails.thumbnailLink, contains('/watch?v=first'));
    });

    test('Moving the highlight removes it from the previous thumbnail', () {
      thumbnails += const Cycle();
      thumbnails += const Cycle();

      expect(isHighlighted(thumbnailWithLink('/watch?v=first')), false);
      expect(isHighlighted(thumbnailWithLink('/watch?v=second')), true);
      expect(
        thumbnailWithLink('/watch?v=first').getAttribute('style'),
        isEmpty,
      );
    });

    test('Going backwards', () {
      thumbnails += const Cycle();
      thumbnails += const Cycle();
      thumbnails -= const Cycle();

      expect(thumbnails.thumbnailLink, contains('/watch?v=first'));
    });

    test('Resetting the current thumbnail\'s style', () {
      thumbnails += const Cycle();
      thumbnails.resetCurrentThumbnail();

      expect(lockups().any(isHighlighted), false);
    });

    test('Skips ads, hidden thumbnails and the thumbnails of YouTube\'s hidden '
        'pages, and stops at the last thumbnail', () {
      for (int i = 0; i < 10; i++) {
        thumbnails += const Cycle();
      }

      expect(thumbnails.cycles, const Cycle(total: 2));
      expect(thumbnails.thumbnailLink, contains('/watch?v=third'));
    });

    test('Only the outermost of nested matches counts as a thumbnail', () {
      thumbnails += const Cycle();

      expect(
        document.queryAll('yt-lockup-view-model').where(isHighlighted),
        isEmpty,
      );
    });

    test('Picks up thumbnails loaded after it was created', () {
      thumbnails += const Cycle();
      thumbnails += const Cycle();
      thumbnails += const Cycle();
      find('ytd-browse:not([hidden]) #contents').appendChild(
        mount(lockupHtml('/watch?v=fourth', '/@fourth')).firstElementChild!,
      );
      thumbnails += const Cycle();

      expect(thumbnails.thumbnailLink, contains('/watch?v=fourth'));
    });

    test('Nothing is selected at first', () {
      expect(thumbnails.cycles.uncycled, true);
      expect(thumbnails.thumbnailLink, isNull);
      expect(thumbnails.channelLink, isNull);
    });
  });

  group('Links |', () {
    test('The channel\'s link from a lockup thumbnail', () {
      mount(homePageHtml);
      thumbnails = Thumbnails(
        tags: UrlHandler.tags('https://www.youtube.com/'),
      );

      thumbnails += const Cycle();

      expect(thumbnails.channelLink, contains('/@firstChannel'));
    });

    test('The channel\'s link from a search result', () {
      mount(searchResultsHtml);
      thumbnails = Thumbnails(
        tags: UrlHandler.tags('https://www.youtube.com/results?search_query=a'),
      );

      thumbnails += const Cycle();

      expect(thumbnails.thumbnailLink, contains('/watch?v=searched'));
      expect(thumbnails.channelLink, contains('/@searchedChannel'));
    });

    test('No channel\'s link on thumbnails without one', () {
      mount(sidebarHtml);
      thumbnails = Thumbnails(
        tags: UrlHandler.tags('https://www.youtube.com/watch?v=a'),
      );

      thumbnails += const Cycle();

      expect(thumbnails.thumbnailLink, contains('/watch?v=related'));
      expect(thumbnails.channelLink, isNull);
    });
  });

  group('Watch Later |', () {
    test('Through the menu of a lockup thumbnail', () async {
      mount(homePageHtml);
      rendersPopupOnClick(
        find('ytd-browse:not([hidden]) button[aria-label="More actions"]'),
        sheetMenu(<String>[
          'Add to queue',
          'Save to Watch later',
          'Save to playlist',
        ]),
      );
      final List<String> clicked = recordMenuClicks();
      thumbnails = Thumbnails(
        tags: UrlHandler.tags('https://www.youtube.com/'),
      );

      thumbnails += const Cycle();
      await thumbnails.addToWatchLater();

      expect(clicked, equals(<String>['Save to Watch later']));
    });

    test('Through the menu of an older kind of thumbnail', () async {
      mount(searchResultsHtml);
      rendersPopupOnClick(
        find('ytd-video-renderer button[aria-label="Action menu"]'),
        legacyMenu(<String>['Add to queue', 'Save to Watch later']),
      );
      final List<String> clicked = recordMenuClicks();
      thumbnails = Thumbnails(
        tags: UrlHandler.tags('https://www.youtube.com/results?search_query=a'),
      );

      thumbnails += const Cycle();
      await thumbnails.addToWatchLater();

      expect(clicked, equals(<String>['Save to Watch later']));
    });

    test('Does nothing when no thumbnail is selected', () async {
      mount(homePageHtml);
      final int Function() clicks = countClicks(
        find('ytd-browse:not([hidden]) button[aria-label="More actions"]'),
      );
      thumbnails = Thumbnails(
        tags: UrlHandler.tags('https://www.youtube.com/'),
      );

      await thumbnails.addToWatchLater();

      expect(clicks(), 0);
    });

    test('Never removes from Watch Later', () {
      expect(Thumbnails.isWatchLaterItem('save to watch later'), true);
      expect(Thumbnails.isWatchLaterItem('watch later'), true);
      expect(Thumbnails.isWatchLaterItem('remove from watch later'), false);
    });
  });
}

String lockupHtml(String videoLink, String channelLink) =>
    '''
  <ytd-rich-item-renderer>
    <div id="content">
      <yt-lockup-view-model>
        <a class="ytLockupViewModelContentImage" href="$videoLink">
          <yt-thumbnail-view-model>9:39</yt-thumbnail-view-model>
        </a>
        <yt-lockup-metadata-view-model>
          <a class="ytLockupMetadataViewModelTitle" href="$videoLink">A video</a>
          <yt-content-metadata-view-model>
            <a href="$channelLink">A channel</a>
          </yt-content-metadata-view-model>
          <button-view-model>
            <button aria-label="More actions">⋮</button>
          </button-view-model>
        </yt-lockup-metadata-view-model>
      </yt-lockup-view-model>
    </div>
  </ytd-rich-item-renderer>
''';

final String homePageHtml =
    '''
  <ytd-page-manager>
    <ytd-search hidden>
      ${lockupHtml('/watch?v=hiddenPage', '/@hiddenPage')}
    </ytd-search>
    <ytd-browse page-subtype="home">
      <div id="contents">
        ${lockupHtml('/watch?v=first', '/@firstChannel')}
        <ytd-rich-item-renderer>
          <div id="content">
            <ytd-ad-slot-renderer>
              <yt-lockup-view-model>
                <a href="https://www.googleadservices.com/pagead/aclk">Ad</a>
              </yt-lockup-view-model>
            </ytd-ad-slot-renderer>
          </div>
        </ytd-rich-item-renderer>
        ${lockupHtml('/watch?v=second', '/@secondChannel')}
        <ytd-rich-section-renderer hidden>
          ${lockupHtml('/watch?v=hiddenShelf', '/@hiddenShelf')}
        </ytd-rich-section-renderer>
        ${lockupHtml('/watch?v=third', '/@thirdChannel')}
      </div>
    </ytd-browse>
  </ytd-page-manager>
  <ytd-popup-container></ytd-popup-container>
''';

const String searchResultsHtml = '''
  <ytd-page-manager>
    <ytd-search>
      <ytd-video-renderer>
        <div id="dismissible">
          <ytd-thumbnail>
            <a id="thumbnail" href="/watch?v=searched">2:31</a>
          </ytd-thumbnail>
          <div id="meta">
            <a id="video-title" href="/watch?v=searched">A searched video</a>
            <div id="menu">
              <ytd-menu-renderer>
                <yt-icon-button id="button" class="dropdown-trigger">
                  <button id="button" aria-label="Action menu">⋮</button>
                </yt-icon-button>
              </ytd-menu-renderer>
            </div>
          </div>
          <div id="channel-info">
            <a id="channel-thumbnail" href="/@searchedChannel">Avatar</a>
          </div>
        </div>
      </ytd-video-renderer>
    </ytd-search>
  </ytd-page-manager>
  <ytd-popup-container></ytd-popup-container>
''';

const String sidebarHtml = '''
  <ytd-page-manager>
    <ytd-watch-flexy>
      <ytd-watch-next-secondary-results-renderer>
        <div id="items">
          <ytd-ad-slot-renderer>
            <yt-lockup-view-model><a href="/watch?v=ad">Ad</a></yt-lockup-view-model>
          </ytd-ad-slot-renderer>
          <yt-lockup-view-model>
            <a class="ytLockupViewModelContentImage" href="/watch?v=related">11:37</a>
            <yt-lockup-metadata-view-model>
              <a href="/watch?v=related">A related video</a>
              <yt-content-metadata-view-model>Some channel</yt-content-metadata-view-model>
            </yt-lockup-metadata-view-model>
          </yt-lockup-view-model>
        </div>
      </ytd-watch-next-secondary-results-renderer>
    </ytd-watch-flexy>
  </ytd-page-manager>
''';
