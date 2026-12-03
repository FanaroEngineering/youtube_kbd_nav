import 'dart:async' show Timer;
import 'dart:js_interop' show FunctionToJSExportedDartFunction;

import 'package:test/test.dart'
    show addTearDown, endsWith, equals, expect, group, isEmpty, setUp, test;
import 'package:web/web.dart'
    show Element, Event, HTMLElement, HTMLVideoElement, document, window;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Shorts;

import 'utils.dart';

void main() {
  late Shorts shorts;

  setUp(() {
    mount(shortsPageHtml);
    shorts = Shorts();
  });

  Element panel(String targetId) =>
      find('ytd-engagement-panel-section-list-renderer[target-id="$targetId"]');

  /// Like YouTube, a little after the panel is asked for.
  void expand(Element panel) => panel
    ..removeAttribute('hidden')
    ..setAttribute('visibility', 'ENGAGEMENT_PANEL_VISIBILITY_EXPANDED');

  group('Player |', () {
    test('Plays and pauses the Short, and nothing else', () {
      final HTMLVideoElement short =
          find('#shorts-player video') as HTMLVideoElement;
      // The video page that YouTube keeps hidden in the background.
      final HTMLVideoElement otherVideo =
          find('#movie_player video') as HTMLVideoElement;

      shorts.togglePlayback();
      expect(short.paused, false);

      shorts.togglePlayback();
      expect(short.paused, true);
      expect(otherVideo.paused, true);
    });
  });

  group('Buttons |', () {
    test('4px further away from the Short, until turned off', () {
      addTearDown(() => shorts.spaceOutButtons(isOn: false));
      String shift([Element? short]) => window
          .getComputedStyle(
            (short ?? document.body!).querySelector(
              'reel-action-bar-view-model',
            )!,
          )
          .translate;
      expect(shift(), 'none');

      shorts
        ..spaceOutButtons(isOn: true)
        ..spaceOutButtons(isOn: true);
      expect(shift(), '4px');
      expect(
        document.querySelectorAll('#youtube-kbd-nav-shorts-buttons-gap').length,
        1,
      );

      // Also the Shorts that YouTube adds as you scroll.
      final HTMLElement nextShort = mount(shortsPageHtml);
      expect(shift(nextShort), '4px');

      shorts.spaceOutButtons(isOn: false);
      expect(shift(), 'none');
      expect(shift(nextShort), 'none');
    });

    test("Like, the Short's", () {
      final int Function() shortClicks = countClicks(
        find('reel-action-bar-view-model like-button-view-model button'),
      );
      final int Function() videoPageClicks = countClicks(
        find('ytd-watch-flexy like-button-view-model button'),
      );

      shorts.like();

      expect(shortClicks(), 1);
      expect(videoPageClicks(), 0);
    });

    test('Dislike, if YouTube shows it', () {
      // It doesn't, currently.
      shorts.dislike();

      find('reel-action-bar-view-model').appendChild(
        mount(
          '<dislike-button-view-model><button>Dislike</button></dislike-button-view-model>',
        ).firstElementChild!,
      );
      final int Function() clicks = countClicks(
        find('dislike-button-view-model button'),
      );

      shorts.dislike();

      expect(clicks(), 1);
    });

    test('Channel', () {
      expect(shorts.channelLink, endsWith('/@shortsChannel/shorts'));
    });
  });

  group('Subscription |', () {
    test('Subscribes', () async {
      final int Function() clicks = countClicks(
        find('button[aria-label="Subscribe"]'),
      );

      await shorts.toggleSubscription();

      expect(clicks(), 1);
    });

    test('Starts unsubscribing through the menu', () async {
      final Element subscribed = find('button[aria-label="Subscribe"]')
        ..setAttribute('aria-label', 'Subscribed')
        ..textContent = 'Subscribed';
      rendersPopupOnClick(
        subscribed,
        sheetMenu(<String>['All', 'Personalized', 'None', 'Unsubscribe']),
      );
      final List<String> clicked = recordMenuClicks();

      await shorts.toggleSubscription();

      expect(clicked, equals(<String>['Unsubscribe']));
    });

    test('Confirms unsubscribing', () async {
      find(
        'ytd-popup-container',
      ).appendChild(mount(unsubscribeDialogHtml).firstElementChild!);
      final int Function() confirmClicks = countClicks(
        find('#confirm-button button'),
      );

      await shorts.toggleSubscription();

      expect(confirmClicks(), 1);
    });
  });

  group('"⋮" Menu |', () {
    test('Opens the description', () async {
      rendersPopupOnClick(
        find('button[aria-label="More actions"]'),
        sheetMenu(<String>['Description', 'Save to playlist']),
      );
      final List<String> clicked = recordMenuClicks();

      await shorts.toggleDescription();

      expect(clicked, equals(<String>['Description']));
    });

    test('Closes the description', () async {
      expand(panel('engagement-panel-structured-description'));
      final int Function() closeClicks = countClicks(
        find('button[aria-label="Close"]'),
      );
      final List<String> clicked = recordMenuClicks();

      await shorts.toggleDescription();

      expect(closeClicks(), 1);
      expect(clicked, isEmpty);
    });

    test('Adds to Watch Later', () async {
      rendersPopupOnClick(
        find('button[aria-label="More actions"]'),
        sheetMenu(<String>['Description', 'Save to playlist']),
      );
      // Clicking "Save to playlist" in the menu opens the playlists' dialog.
      find('ytd-popup-container').addEventListener(
        'click',
        ((Event event) {
          if ((event.target! as Element).textContent!.trim() ==
              'Save to playlist') {
            find('ytd-popup-container').appendChild(
              mount(
                sheetMenu(<String>['Watch later', 'Some playlist']),
              ).firstElementChild!,
            );
          }
        }).toJS,
      );
      final List<String> clicked = recordMenuClicks();

      await shorts.addToWatchLater();

      expect(clicked, equals(<String>['Save to playlist', 'Watch later']));
    });
  });

  group('Comments |', () {
    test('Opens the comments, then the comment box', () async {
      final Element comments = panel('engagement-panel-comments-section');
      find('button[aria-label="View 1,450 comments"]').addEventListener(
        'click',
        ((Event _) {
          Timer(const Duration(milliseconds: 100), () => expand(comments));
        }).toJS,
      );
      final int Function() placeholderClicks = countClicks(
        find('#simplebox-placeholder'),
      );

      await shorts.commentBoxFocus();

      expect(placeholderClicks(), 1);
    });

    test('Leaves the comment box, and comes back to it', () async {
      final Element comments = panel('engagement-panel-comments-section');
      expand(comments);
      final HTMLElement commentBox =
          (comments.querySelector('ytd-comments')!..appendChild(
                      mount(
                        '<div contenteditable="true">My comment</div>',
                      ).firstElementChild!,
                    ))
                    .querySelector('[contenteditable="true"]')!
                as HTMLElement
            ..focus();

      await shorts.commentBoxFocus();
      expect(document.activeElement == commentBox, false);

      await shorts.commentBoxFocus();
      expect(document.activeElement, commentBox);
    });
  });

  group('The new layout |', () {
    setUp(() {
      // Instead of the other layout's.
      find('ytd-page-manager').parentElement!.remove();
      mount(
        shortsPageHtml.replaceAll(
          'ytd-reel-video-renderer',
          'ytd-reel-video-renderer-cow',
        ),
      );
    });

    test('The same buttons and channel', () async {
      final int Function() likes = countClicks(
        find('reel-action-bar-view-model like-button-view-model button'),
      );
      final int Function() subscribes = countClicks(
        find('button[aria-label="Subscribe"]'),
      );
      rendersPopupOnClick(
        find('button[aria-label="More actions"]'),
        sheetMenu(<String>['Description', 'Save to playlist']),
      );
      final List<String> clicked = recordMenuClicks();

      shorts.like();
      await shorts.toggleSubscription();
      await shorts.toggleDescription();

      expect(likes(), 1);
      expect(subscribes(), 1);
      expect(clicked, equals(<String>['Description']));
      expect(shorts.channelLink, endsWith('/@shortsChannel/shorts'));
    });
  });

  test('Nothing breaks without a Short', () async {
    find('ytd-shorts').remove();
    final List<String> clicked = recordMenuClicks();

    shorts
      ..togglePlayback()
      ..like()
      ..dislike();
    await shorts.toggleSubscription();
    await shorts.toggleDescription();
    await shorts.commentBoxFocus();

    expect(shorts.channelLink, null);
    expect(clicked, isEmpty);
  });
}

const String shortsPageHtml = '''
  <ytd-page-manager>
    <ytd-watch-flexy hidden>
      <div id="movie_player"><video muted></video></div>
      <ytd-watch-metadata>
        <like-button-view-model><button>Like</button></like-button-view-model>
      </ytd-watch-metadata>
    </ytd-watch-flexy>

    <ytd-shorts>
      <div id="shorts-container">
        <ytd-reel-video-renderer>
          <div id="short-video-container">
            <ytd-player>
              <!-- Muted, which browsers let play without the user doing anything. -->
              <div id="shorts-player"><video muted></video></div>
            </ytd-player>
          </div>
          <ytd-shorts-player-controls>
            <div id="menu-button">
              <button-view-model><button aria-label="More actions">⋮</button></button-view-model>
            </div>
          </ytd-shorts-player-controls>
          <yt-reel-metapanel-view-model>
            <yt-reel-channel-bar-view-model>
              <span><a href="/@shortsChannel/shorts">@shortsChannel</a></span>
              <button-view-model><button aria-label="Subscribe">Subscribe</button></button-view-model>
            </yt-reel-channel-bar-view-model>
          </yt-reel-metapanel-view-model>
          <reel-action-bar-view-model>
            <like-button-view-model>
              <button aria-label="Like this video">Like</button>
            </like-button-view-model>
            <button-view-model><button aria-label="View 1,450 comments">Comments</button></button-view-model>
            <button-view-model><button aria-label="Share">Share</button></button-view-model>
          </reel-action-bar-view-model>
        </ytd-reel-video-renderer>
      </div>

      <div id="shorts-panel-container">
        <ytd-engagement-panel-section-list-renderer
            target-id="engagement-panel-comments-section"
            visibility="ENGAGEMENT_PANEL_VISIBILITY_HIDDEN" hidden>
          <ytd-comments>
            <ytd-comment-simplebox-renderer>
              <div id="placeholder-area">
                <yt-formatted-string id="simplebox-placeholder">Add a comment...</yt-formatted-string>
              </div>
            </ytd-comment-simplebox-renderer>
          </ytd-comments>
        </ytd-engagement-panel-section-list-renderer>
        <ytd-engagement-panel-section-list-renderer
            target-id="engagement-panel-structured-description"
            visibility="ENGAGEMENT_PANEL_VISIBILITY_HIDDEN" hidden>
          <button-view-model><button aria-label="Close">✕</button></button-view-model>
        </ytd-engagement-panel-section-list-renderer>
      </div>
    </ytd-shorts>
  </ytd-page-manager>

  <ytd-popup-container></ytd-popup-container>
''';
