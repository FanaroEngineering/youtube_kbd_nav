import 'package:test/test.dart' show contains, expect, group, isNull, test;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show UrlHandler;

void main() {
  group('URL to Tag Conversion |', () {
    test('Main Page', () {
      final String tags = UrlHandler.tags('https://www.youtube.com/');

      expect(tags, contains('ytd-rich-item-renderer'));
    });

    test('Watch Page', () {
      final String tags = UrlHandler.tags(
        'https://www.youtube.com/watch?v=code',
      );

      expect(
        tags,
        contains(
          'ytd-watch-next-secondary-results-renderer yt-lockup-view-model',
        ),
      );
      expect(tags, contains('ytd-compact-video-renderer'));
    });

    test('Search Results Page', () {
      final String tags = UrlHandler.tags(
        'https://www.youtube.com/results?search_query=dart',
      );

      expect(tags, contains('ytd-video-renderer'));
      expect(tags, contains('ytd-channel-renderer'));
      expect(tags, contains('yt-lockup-view-model'));
    });

    test('Playlist Page', () {
      final String tags = UrlHandler.tags(
        'https://www.youtube.com/playlist?list=WL',
      );

      expect(tags, contains('ytd-playlist-video-renderer'));
      expect(tags, contains('yt-lockup-view-model'));
    });

    test('Channel Pages', () {
      for (final String url in <String>[
        'https://www.youtube.com/@Fireship',
        'https://www.youtube.com/@Fireship/videos',
        'https://www.youtube.com/channel/UCsBjURrPoezykLs9EqgamOA',
        'https://www.youtube.com/c/Fireship',
        'https://www.youtube.com/user/someone',
      ]) {
        expect(UrlHandler.isChannel(url), true, reason: url);
        expect(UrlHandler.tags(url), contains('ytd-grid-video-renderer'));
      }
    });

    test('A channel whose name contains "watch" isn\'t a video page', () {
      const String url = 'https://www.youtube.com/@WatchMojo';

      expect(UrlHandler.isVideo(url), false);
      expect(UrlHandler.isChannel(url), true);
    });

    test('Default Page', () {
      expect(UrlHandler.tags(''), UrlHandler.tags('https://www.youtube.com/'));
      expect(
        UrlHandler.tags('https://www.youtube.com/feed/subscriptions'),
        UrlHandler.tags('https://www.youtube.com/'),
      );
    });
  });

  group('Page Types |', () {
    test('Video Page', () {
      expect(UrlHandler.isVideo('https://www.youtube.com/watch?v=code'), true);
      expect(UrlHandler.isVideo('https://www.youtube.com/'), false);
      expect(UrlHandler.isVideo('https://www.youtube.com/shorts/code'), false);
    });

    test('Shorts', () {
      expect(UrlHandler.isShorts('https://www.youtube.com/shorts/code'), true);
      expect(
        UrlHandler.isShorts('https://www.youtube.com/watch?v=code'),
        false,
      );
      // A channel's Shorts tab.
      expect(
        UrlHandler.isShorts('https://www.youtube.com/@handle/shorts'),
        false,
      );
    });

    test('Watch Later Playlist', () {
      expect(UrlHandler.isWatchLater(UrlHandler.watchLater), true);
      expect(
        UrlHandler.isWatchLater('https://www.youtube.com/playlist?list=WL&a=b'),
        true,
      );
      expect(
        UrlHandler.isWatchLater('https://www.youtube.com/playlist?list=PL123'),
        false,
      );
    });
  });

  group('Link Handling |', () {
    test('Prefix a link if it has only the ending', () {
      const String link = '/watch?v=lajd;slf';

      final String completeLink = UrlHandler.prefixedLink(link);

      expect(completeLink, 'https://www.youtube.com$link');
    });
  });

  group('Link Shortening |', () {
    test(
      'Same link shortening youtube does when you right-click on a video',
      () {
        const String completeLink = 'https://www.youtube.com/watch?v=code';

        final String? shortenedLink = UrlHandler.shortenLink(completeLink);

        expect(shortenedLink, 'https://youtu.be/code');
      },
    );

    test('Drops the other parameters (playlist, timestamp, etc.)', () {
      const String completeLink =
          'https://www.youtube.com/watch?v=code&list=PL123&index=2&t=42s';

      expect(UrlHandler.shortenLink(completeLink), 'https://youtu.be/code');
    });

    test('Shorts, like YouTube shares them', () {
      expect(
        UrlHandler.shortenLink('https://www.youtube.com/shorts/code?feature=x'),
        'https://youtube.com/shorts/code',
      );
    });

    test('Only videos can be shortened', () {
      expect(UrlHandler.shortenLink('https://www.youtube.com/'), isNull);
      expect(UrlHandler.shortenLink('https://www.youtube.com/shorts/'), isNull);
    });
  });

  test('Video IDs, of video pages and Shorts', () {
    expect(
      UrlHandler.videoId('https://www.youtube.com/watch?v=code&list=WL&t=42s'),
      'code',
    );
    expect(UrlHandler.videoId('https://www.youtube.com/shorts/code'), 'code');
    expect(UrlHandler.videoId('/shorts/code?feature=share'), 'code');
    expect(UrlHandler.videoId('https://www.youtube.com/shorts/'), isNull);
    expect(UrlHandler.videoId('https://www.youtube.com/'), isNull);
  });
}
