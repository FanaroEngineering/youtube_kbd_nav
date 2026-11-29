import 'dart:async' show Future;

import 'package:web/web.dart' show Document, Element, document;

import 'annotations.dart' show VisibleForTesting;
import 'dom.dart';

/// YouTube's menus (the "⋮" ones) and dialogs (e.g. "Save to...") all get
/// rendered lazily into the `ytd-popup-container` at the end of the page.
///
/// YouTube currently has two generations of menus:
///
/// - the newer `yt-sheet-view-model` > `yt-list-item-view-model` ones, used
///   by the `yt-lockup-view-model` thumbnails; and
/// - the older `ytd-menu-popup-renderer` > `ytd-menu-service-item-renderer`
///   ones, still used e.g. by `ytd-video-renderer` in search results.
class Popups {
  static const String _popupsQuery =
      'ytd-popup-container tp-yt-iron-dropdown, '
      'ytd-popup-container tp-yt-paper-dialog';
  static const String _itemsQuery =
      'yt-list-item-view-model, '
      'ytd-menu-service-item-renderer, '
      'ytd-menu-navigation-item-renderer, '
      'ytd-playlist-add-to-option-renderer';
  static const String _clickableQuery =
      'button, a, tp-yt-paper-checkbox, tp-yt-paper-item';

  final Document _document;

  Popups({@VisibleForTesting.document() Document? doc})
    : _document = doc ?? document;

  /// The popups currently on screen. Closed popups stay in the DOM, only
  /// hidden.
  List<Element> get openPopups => _document
      .queryAll(_popupsQuery)
      .where(
        (Element popup) =>
            popup.isRendered && popup.getAttribute('aria-hidden') != 'true',
      )
      .toList();

  /// The first rendered element matching [selectors] inside an open popup.
  Element? findInOpenPopups(String selectors) {
    for (final Element popup in openPopups) {
      for (final Element match in popup.queryAll(selectors)) {
        if (match.isRendered) return match;
      }
    }
    return null;
  }

  /// The clickable part of the first menu item, in an open popup, whose label
  /// satisfies [matches]. Labels are lower-cased, with collapsed whitespace.
  Element? findItem(bool Function(String label) matches) {
    for (final Element popup in openPopups) {
      for (final Element item in popup.queryAll(_itemsQuery)) {
        if (item.isRendered && matches(item.normalizedText)) {
          return item.querySelector(_clickableQuery) ?? item;
        }
      }
    }
    return null;
  }

  /// Clicks the menu item whose label satisfies [matches].
  ///
  /// If no open popup has such an item, [opener] is clicked first, and then
  /// we wait for YouTube to render the popup. Returns whether an item got
  /// clicked.
  Future<bool> clickItem(
    Element? opener,
    bool Function(String label) matches, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    Element? item = findItem(matches);
    if (item == null && opener != null) {
      opener.click();
      item = await waitFor(() => findItem(matches), timeout: timeout);
    }
    item?.click();
    return item != null;
  }

  /// The "Unsubscribe" button of YouTube's "Unsubscribe from ...?" dialog,
  /// if that dialog is open.
  Element? get unsubscribeConfirmation {
    final Element? dialog = findInOpenPopups('yt-confirm-dialog-renderer');
    if (dialog == null || !dialog.normalizedText.contains('unsubscribe')) {
      return null;
    }
    return dialog.queryFirstOf(const <String>[
      '#confirm-button button',
      '#confirm-button',
    ]);
  }
}
