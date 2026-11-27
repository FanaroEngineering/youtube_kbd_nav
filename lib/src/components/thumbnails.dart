import 'dart:async' show Future;

import 'package:meta/meta.dart' show immutable;
import 'package:web/web.dart'
    show
        Document,
        Element,
        HTMLAnchorElement,
        HTMLElement,
        ScrollIntoViewOptions,
        document;

import '../utils/annotations.dart' show VisibleForTesting;
import '../utils/dom.dart';
import '../utils/popups.dart' show Popups;
import 'cycle.dart' show Cycle;

@immutable
class Thumbnails {
  /// Marks the currently selected thumbnail, so that it can be found (and
  /// unmarked) later, even after YouTube has added or removed thumbnails.
  static const String _selectedAttribute = 'data-youtube-kbd-nav-selected';

  static const String _adsQuery =
      'ytd-ad-slot-renderer, ytd-in-feed-ad-layout-renderer';

  /// The button that opens a thumbnail's "⋮" menu, from the newest to the
  /// oldest kind of thumbnail.
  static const List<String> _menuButtonQueries = <String>[
    'yt-lockup-metadata-view-model button-view-model button',
    'ytm-shorts-lockup-view-model button[aria-label]',
    'ytd-menu-renderer > yt-icon-button button',
    'ytd-menu-renderer > yt-button-shape button',
    'ytd-menu-renderer button',
  ];

  static const String _channelLinksQuery =
      'a[href^="/@"], '
      'a[href*="youtube.com/@"], '
      'a[href^="/channel/"], '
      'a[href^="/c/"], '
      'a[href^="/user/"]';

  final String _tags;
  final List<Element> _thumbnails;
  final Document _document;
  final Cycle _cycles;

  Thumbnails({
    required String tags,
    Cycle? cycles,
    @VisibleForTesting.document() Document? doc,
  }) : this._(tags, _query(tags, doc ?? document), doc ?? document, cycles);

  Thumbnails._(this._tags, this._thumbnails, this._document, Cycle? cycles)
    : _cycles = cycles ?? const Cycle();

  /// The thumbnails on the current page, in document order, without:
  ///
  /// - the ones on YouTube's hidden pages (see `activePage`);
  /// - the ones nested inside another match (e.g. the `yt-lockup-view-model`
  ///   inside a `ytd-rich-item-renderer`);
  /// - ads; and
  /// - hidden ones (e.g. a collapsed shelf).
  static List<Element> _query(String tags, Document doc) {
    final Element page = doc.activePage;
    return page
        .queryAll(tags)
        .where(
          (Element thumbnail) =>
              thumbnail.parentElement?.closest(tags) == null &&
              thumbnail.closest(_adsQuery) == null &&
              thumbnail.querySelector(_adsQuery) == null &&
              thumbnail.closest('[hidden]') == null,
        )
        .toList();
  }

  Cycle get cycles => _cycles;

  Thumbnails operator +(Cycle cycle) => _move((Cycle c) => c + cycle);

  Thumbnails operator -(Cycle cycle) => _move((Cycle c) => c - cycle);

  /// Thumbnails keep getting loaded (infinite scrolling) or removed, so every
  /// move queries them again.
  Thumbnails _move(Cycle Function(Cycle) step) {
    final List<Element> thumbnails = _query(_tags, _document);
    final int max = thumbnails.length - 1;
    final Cycle current = Cycle(
      total: _cycles.total > max ? max : _cycles.total,
      max: max,
    );
    final Thumbnails moved = Thumbnails._(
      _tags,
      thumbnails,
      _document,
      step(current),
    );
    moved._highlight();
    return moved;
  }

  void _highlight() {
    resetCurrentThumbnail();
    final HTMLElement? thumbnail = _currentThumbnail;
    if (thumbnail == null) return;

    thumbnail.setAttribute(_selectedAttribute, '');
    thumbnail.style.outline = 'red solid';
    thumbnail.style.outlineOffset = '-1px';
    thumbnail.scrollIntoView(_scrollOptions);
  }

  /// Keeps the thumbnail in the middle of the screen, instead of hidden
  /// behind YouTube's sticky header.
  static final ScrollIntoViewOptions _scrollOptions = ScrollIntoViewOptions(
    block: 'center',
  );

  HTMLElement? get _currentThumbnail =>
      _cycles.isValid ? _thumbnails[_cycles.total] as HTMLElement : null;

  /// Removes the highlight from whichever thumbnail has it.
  void resetCurrentThumbnail() {
    for (final Element thumbnail in _document.queryAll(
      '[$_selectedAttribute]',
    )) {
      thumbnail.removeAttribute(_selectedAttribute);
      (thumbnail as HTMLElement).style
        ..removeProperty('outline')
        ..removeProperty('outline-offset');
    }
  }

  String? get thumbnailLink =>
      (_currentThumbnail?.querySelector('a[href]') as HTMLAnchorElement?)?.href;

  /// YouTube doesn't show the channel on every kind of thumbnail (e.g. not on
  /// the ones on a video page's sidebar), in which case this is `null`.
  String? get channelLink =>
      (_currentThumbnail?.querySelector(_channelLinksQuery)
              as HTMLAnchorElement?)
          ?.href;

  /// Opens the thumbnail's "⋮" menu and clicks on "Save to Watch later".
  Future<void> addToWatchLater() async {
    final HTMLElement? thumbnail = _currentThumbnail;
    if (thumbnail == null) return;

    final List<Element> menuButtons = <Element>[
      for (final String query in _menuButtonQueries)
        ...thumbnail.queryAll(query),
    ];
    final Element? menuButton =
        menuButtons.where((Element button) => button.isRendered).firstOrNull ??
        menuButtons.firstOrNull;

    await Popups(doc: _document).clickItem(menuButton, isWatchLaterItem);
  }

  /// "Save to Watch later", but not "Remove from Watch later" (on the Watch
  /// Later playlist itself).
  static bool isWatchLaterItem(String label) =>
      label.contains('watch later') && !label.contains('remove');
}
