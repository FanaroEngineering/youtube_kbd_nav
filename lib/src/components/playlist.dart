import 'package:meta/meta.dart' show immutable;
import 'package:web/web.dart' show Document, Element, document;

import '../utils/annotations.dart' show VisibleForTesting;
import '../utils/dom.dart';

/// A playlist's page, e.g. the Watch Later one.
@immutable
class Playlist {
  final Document _document;

  Playlist({@VisibleForTesting.document() Document? doc})
    : _document = doc ?? document;

  /// Clicks on the playlist's "Play all" button.
  ///
  /// The page has a few copies of its header (for different window widths),
  /// so we look for the one that's actually on screen.
  void playAll() {
    final Element page = _document.activePage;

    final Element? playAllLink = page
        .queryAll(
          'yt-page-header-view-model a[href*="/watch"][href*="list="], '
          'ytd-playlist-header-renderer a[href*="/watch"][href*="list="]',
        )
        .where((Element link) => link.isRendered)
        .firstOrNull;

    (playAllLink ??
            page.querySelector('ytd-thumbnail-overlay-side-panel-renderer'))
        ?.click();
  }
}
