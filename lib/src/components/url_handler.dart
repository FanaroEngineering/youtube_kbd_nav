class UrlHandler {
  static const String youtubeHome = 'https://www.youtube.com',
      history = 'https://www.youtube.com/feed/history',
      watchLater = 'https://www.youtube.com/playlist?list=WL';

  // Most of YouTube's thumbnails are now `yt-lockup-view-model`s. The older
  // `ytd-*-renderer`s are kept around because YouTube still uses some of them
  // and A/B-tests the rest.
  //
  // Selectors can match nested elements (e.g. a `ytd-rich-item-renderer`
  // wraps a `yt-lockup-view-model`), in which case only the outermost one is
  // used. See `Thumbnails`.
  static const String _watchTags =
          'ytd-watch-next-secondary-results-renderer yt-lockup-view-model, '
          'ytd-compact-video-renderer, '
          'ytd-compact-radio-renderer, '
          'ytd-compact-playlist-renderer, '
          'ytd-compact-movie-renderer',
      _historyTags =
          'ytd-video-renderer, '
          'yt-lockup-view-model, '
          'ytm-shorts-lockup-view-model',
      _resultsTags =
          'ytd-video-renderer, '
          'ytd-channel-renderer, '
          'ytd-playlist-renderer, '
          'ytd-radio-renderer, '
          'ytd-movie-renderer, '
          'yt-lockup-view-model, '
          'ytm-shorts-lockup-view-model',
      _homeTags =
          'ytd-rich-item-renderer, '
          'ytd-video-renderer, '
          'ytd-grid-video-renderer, '
          'yt-lockup-view-model, '
          'ytm-shorts-lockup-view-model',
      _channelTags =
          'ytd-rich-item-renderer, '
          'ytd-video-renderer, '
          'ytd-grid-video-renderer, '
          'ytd-playlist-renderer, '
          'ytd-channel-renderer, '
          'ytd-grid-channel-renderer, '
          'yt-lockup-view-model, '
          'ytm-shorts-lockup-view-model',
      _playlistTags =
          'ytd-playlist-video-renderer, '
          'yt-lockup-view-model';

  static String _path(String url) => Uri.tryParse(url)?.path ?? '';

  static String tags(String url) {
    final String path = _path(url);

    if (path == '/watch') return _watchTags;
    if (path.startsWith('/feed/history')) return _historyTags;
    if (path == '/playlist') return _playlistTags;
    if (path == '/results') return _resultsTags;
    if (isChannel(url)) return _channelTags;
    return _homeTags;
  }

  static bool isVideo(String url) => _path(url) == '/watch';

  /// The ID of the video of a video page or a Short (e.g. `dQw4w9WgXcQ` for
  /// `/watch?v=dQw4w9WgXcQ` or `/shorts/dQw4w9WgXcQ`), or `null` on other
  /// pages.
  static String? videoId(String url) {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null) return null;
    if (uri.path == '/watch') return uri.queryParameters['v'];

    final List<String> segments = uri.pathSegments;
    return segments.length >= 2 &&
            segments.first == 'shorts' &&
            segments[1].isNotEmpty
        ? segments[1]
        : null;
  }

  static bool isShorts(String url) => _path(url).startsWith('/shorts/');

  static bool isPlaylist(String url) => _path(url) == '/playlist';

  static bool isWatchLater(String url) =>
      isPlaylist(url) && Uri.tryParse(url)?.queryParameters['list'] == 'WL';

  /// Channels are mostly under `/@handle` nowadays, but the older formats
  /// still work.
  static bool isChannel(String url) {
    final String path = _path(url);
    return path.startsWith('/@') ||
        path.startsWith('/channel/') ||
        path.startsWith('/c/') ||
        path.startsWith('/user/');
  }

  static String prefixedLink(String url) =>
      url.startsWith('https://') ? url : youtubeHome + url;

  /// `https://www.youtube.com/watch?v=<id>&...` → `https://youtu.be/<id>`,
  /// and `https://www.youtube.com/shorts/<id>?...` →
  /// `https://youtube.com/shorts/<id>`.
  ///
  /// Returns `null` if [url] isn't a video's URL.
  static String? shortenLink(String url) {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null) return null;

    // Like the links YouTube shares Shorts with.
    final List<String> segments = uri.pathSegments;
    if (segments.length >= 2 &&
        segments.first == 'shorts' &&
        segments[1].isNotEmpty) {
      return 'https://youtube.com/shorts/${segments[1]}';
    }

    final String? videoId = uri.queryParameters['v'];
    return videoId == null || videoId.isEmpty
        ? null
        : 'https://youtu.be/$videoId';
  }
}
