import 'dart:async' show Future;

import 'package:meta/meta.dart' show immutable;
import 'package:web/web.dart'
    show Document, Element, HTMLAnchorElement, HTMLElement, document;

import '../utils/annotations.dart' show VisibleForTesting;
import '../utils/dom.dart';
import '../utils/popups.dart' show Popups;
import 'thumbnails.dart' show Thumbnails;

/// The buttons on a video's page.
///
/// Some of these rely on YouTube's (English) labels, as there's nothing else
/// telling the buttons and menu items apart.
@immutable
class VideoButtons {
  final Document _document;

  VideoButtons({@VisibleForTesting.document() Document? doc})
    : _document = doc ?? document;

  Popups get _popups => Popups(doc: _document);

  /// YouTube keeps the video page (`ytd-watch-flexy`) around, hidden, even
  /// when on other pages. And other pages stay around, hidden, while on the
  /// video page.
  Element get _watchPage =>
      _document.querySelector('ytd-watch-flexy:not([hidden])') ??
      _document.activePage;

  /// The title, channel, buttons and description below the video.
  Element get _metadata =>
      _watchPage.querySelector('ytd-watch-metadata') ?? _watchPage;

  // --------------------------------------------------------------------------
  // Like & Dislike

  void like() => _metadata.queryFirstOf(const <String>[
    'like-button-view-model button',
    '#segmented-like-button button',
    'ytd-toggle-button-renderer button',
  ])?.click();

  void dislike() => _metadata.queryFirstOf(const <String>[
    'dislike-button-view-model button',
    '#segmented-dislike-button button',
  ])?.click();

  // --------------------------------------------------------------------------
  // Subscription

  /// Subscribes, or starts unsubscribing.
  ///
  /// Unsubscribing goes through YouTube's notifications menu ("Subscribed ▾")
  /// and then YouTube asks for a confirmation, which you give by toggling
  /// again.
  Future<void> toggleSubscription() async {
    final Element? confirmUnsubscribe = _unsubscribeConfirmation;
    if (confirmUnsubscribe != null) {
      confirmUnsubscribe.click();
      return;
    }

    final Element? renderer = _metadata.queryFirstOf(const <String>[
      '#subscribe-button ytd-subscribe-button-renderer',
      'ytd-subscribe-button-renderer',
    ]);
    if (renderer == null) return;

    final Element? notificationsMenuButton = renderer.querySelector(
      '#notification-preference-button button',
    );
    // While unsubscribed, YouTube keeps the notifications button in the DOM,
    // but marks it as `invisible`.
    final bool isSubscribed =
        renderer.hasAttribute('subscribed') ||
        (notificationsMenuButton != null &&
            notificationsMenuButton.closest('[invisible], [hidden]') == null);

    if (isSubscribed) {
      await _popups.clickItem(
        notificationsMenuButton,
        (String label) => label.contains('unsubscribe'),
      );
    } else {
      renderer
          .queryAll('button')
          .where(
            (Element button) =>
                button.closest('#notification-preference-button') == null,
          )
          .firstOrNull
          ?.click();
    }
  }

  /// The "Unsubscribe" button of YouTube's "Unsubscribe from ...?" dialog,
  /// if that dialog is open.
  Element? get _unsubscribeConfirmation {
    final Element? dialog = _popups.findInOpenPopups(
      'yt-confirm-dialog-renderer',
    );
    if (dialog == null || !dialog.normalizedText.contains('unsubscribe')) {
      return null;
    }
    return dialog.queryFirstOf(const <String>[
      '#confirm-button button',
      '#confirm-button',
    ]);
  }

  // --------------------------------------------------------------------------
  // Watch Later

  /// Opens the "Save" dialog and checks the "Watch later" playlist.
  ///
  /// Depending on the window's width, "Save" is either one of the buttons
  /// below the video, or inside the "..." menu next to them.
  Future<void> addToWatchLater() async {
    final Element? saveButton = _metadata
        .queryAll('#actions button[aria-label]')
        .where(
          (Element button) =>
              button.isRendered &&
              (button.getAttribute('aria-label') ?? '')
                  .toLowerCase()
                  .startsWith('save'),
        )
        .firstOrNull;

    if (saveButton != null) {
      await _popups.clickItem(saveButton, Thumbnails.isWatchLaterItem);
      return;
    }

    final Element? moreActionsButton = _metadata
        .queryAll(
          '#actions ytd-menu-renderer > yt-button-shape button, '
          '#actions ytd-menu-renderer > yt-icon-button button',
        )
        .where((Element button) => button.isRendered)
        .firstOrNull;
    final bool saveDialogOpened = await _popups.clickItem(
      moreActionsButton,
      (String label) => label.startsWith('save'),
    );
    if (saveDialogOpened) {
      // The dialog's playlists are fetched from the network after it opens.
      final Element? watchLater = await waitFor(
        () => _popups.findItem(Thumbnails.isWatchLaterItem),
      );
      watchLater?.click();
    }
  }

  // --------------------------------------------------------------------------
  // Others

  void notificationPopUp() => _document.queryFirstOf(const <String>[
    'ytd-masthead ytd-notification-topbar-button-renderer button',
    'ytd-masthead ytd-notification-topbar-button-shape-renderer button',
    'ytd-notification-topbar-button-renderer button',
  ])?.click();

  /// Focuses on the comment box, or blurs it if it's already focused.
  ///
  /// YouTube only loads the comments once they're scrolled into view, and only
  /// creates the actual comment box once its placeholder is clicked.
  void commentBoxFocus() {
    final Element page = _watchPage;

    final HTMLElement? commentBox =
        page.querySelector('ytd-comments [contenteditable="true"]')
            as HTMLElement?;
    if (commentBox != null && commentBox.isRendered) {
      _document.activeElement == commentBox
          ? commentBox.blur()
          : commentBox.focus();
      commentBox.scrollIntoView();
      return;
    }

    final Element? placeholder =
        page.querySelector('#simplebox-placeholder') ??
        page.querySelector('#placeholder-area');
    if (placeholder != null) {
      placeholder.scrollIntoView();
      placeholder.click();
    } else {
      page.querySelector('ytd-comments')?.scrollIntoView();
    }
  }

  String? get channelLink =>
      (_metadata.queryFirstOf(const <String>[
                'ytd-video-owner-renderer a[href]',
                '#owner ytd-channel-name a[href]',
                '.ytd-channel-name > a[href]',
              ])
              as HTMLAnchorElement?)
          ?.href;

  void toggleDescription() {
    final Element? expander = _metadata.queryFirstOf(const <String>[
      '#description-inline-expander',
      'ytd-text-inline-expander',
    ]);
    if (expander == null) return;

    expander
        .querySelector(
          expander.hasAttribute('is-expanded') ? '#collapse' : '#expand',
        )
        ?.click();
  }
}
