import 'dart:js_interop' show FunctionToJSExportedDartFunction;

import 'package:test/test.dart'
    show contains, equals, expect, group, isEmpty, setUp, test;
import 'package:web/web.dart' show Element, Event, HTMLElement, document;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show VideoButtons;

import 'utils.dart';

void main() {
  late VideoButtons videoButtons;

  setUp(() {
    mount(watchPageHtml);
    videoButtons = VideoButtons();
  });

  group('Like & Dislike |', () {
    test('Like', () {
      final int Function() clicks = countClicks(
        find('like-button-view-model button'),
      );

      videoButtons.like();

      expect(clicks(), 1);
    });

    test('Dislike', () {
      final int Function() clicks = countClicks(
        find('dislike-button-view-model button'),
      );

      videoButtons.dislike();

      expect(clicks(), 1);
    });
  });

  group('Subscription |', () {
    test('Subscribes when not subscribed', () async {
      final int Function() subscribeClicks = countClicks(
        find('#subscribe-button yt-smartimation button'),
      );
      final int Function() notificationsClicks = countClicks(
        find('#notification-preference-button button'),
      );

      await videoButtons.toggleSubscription();

      expect(subscribeClicks(), 1);
      expect(notificationsClicks(), 0);
    });

    test('Starts unsubscribing through the notifications menu', () async {
      find('#notification-preference-button').removeAttribute('invisible');
      rendersPopupOnClick(
        find('#notification-preference-button button'),
        legacyMenu(<String>['All', 'Personalized', 'None', 'Unsubscribe']),
      );
      final List<String> clicked = recordMenuClicks();
      final int Function() subscribeClicks = countClicks(
        find('#subscribe-button yt-smartimation button'),
      );

      await videoButtons.toggleSubscription();

      expect(clicked, equals(<String>['Unsubscribe']));
      expect(subscribeClicks(), 0);
    });

    test('Confirms unsubscribing', () async {
      find(
        'ytd-popup-container',
      ).appendChild(mount(unsubscribeDialogHtml).firstElementChild!);
      final int Function() confirmClicks = countClicks(
        find('#confirm-button button'),
      );

      await videoButtons.toggleSubscription();

      expect(confirmClicks(), 1);
    });
  });

  group('Watch Later |', () {
    test('Through the "Save" button', () async {
      rendersPopupOnClick(
        find('button[aria-label="Save to playlist"]'),
        sheetMenu(<String>['Watch later', 'Some playlist']),
      );
      final List<String> clicked = recordMenuClicks();

      await videoButtons.addToWatchLater();

      expect(clicked, equals(<String>['Watch later']));
    });

    test('Through the "..." menu, on narrow windows', () async {
      find('#flexible-item-buttons').setAttribute('hidden', '');
      rendersPopupOnClick(
        find('button[aria-label="More actions"]'),
        legacyMenu(<String>['Save', 'Report']),
      );
      // Clicking "Save" in the menu opens the "Save to..." dialog.
      find('ytd-popup-container').addEventListener(
        'click',
        ((Event event) {
          if ((event.target! as Element).textContent!.trim() == 'Save') {
            find('ytd-popup-container').appendChild(
              mount(
                sheetMenu(<String>['Watch later', 'Some playlist']),
              ).firstElementChild!,
            );
          }
        }).toJS,
      );
      final List<String> clicked = recordMenuClicks();

      await videoButtons.addToWatchLater();

      expect(clicked, equals(<String>['Save', 'Watch later']));
    });
  });

  group('Description |', () {
    test('Expands and then collapses the description', () {
      final Element expander = find('#description-inline-expander');
      final int Function() expandClicks = countClicks(find('#expand'));
      final int Function() collapseClicks = countClicks(find('#collapse'));

      videoButtons.toggleDescription();
      expect(expandClicks(), 1);

      expander.setAttribute('is-expanded', '');
      videoButtons.toggleDescription();
      expect(collapseClicks(), 1);
      expect(expandClicks(), 1);
    });
  });

  group('Comment Box |', () {
    test('Clicks on the placeholder if there\'s no comment box yet', () {
      final int Function() clicks = countClicks(find('#simplebox-placeholder'));

      videoButtons.commentBoxFocus();

      expect(clicks(), 1);
    });

    test('Toggles the focus on the comment box', () {
      find('ytd-comments').appendChild(
        mount(
          '<div id="contenteditable-root" contenteditable="true"></div>',
        ).firstElementChild!,
      );
      final HTMLElement commentBox =
          find('#contenteditable-root') as HTMLElement;

      videoButtons.commentBoxFocus();
      expect(document.activeElement, commentBox);

      videoButtons.commentBoxFocus();
      expect(document.activeElement == commentBox, false);
    });
  });

  group('Others |', () {
    test('Notification Pop Up', () {
      final int Function() clicks = countClicks(
        find('ytd-notification-topbar-button-renderer button'),
      );

      videoButtons.notificationPopUp();

      expect(clicks(), 1);
    });

    test('The channel\'s link is the video\'s, not a hidden page\'s', () {
      expect(videoButtons.channelLink, contains('/@dummyChannel'));
    });

    test('Nothing breaks without a video page', () async {
      document.querySelector('ytd-watch-flexy')!.remove();
      final List<String> clicked = recordMenuClicks();

      videoButtons
        ..like()
        ..dislike()
        ..toggleDescription()
        ..commentBoxFocus();
      await videoButtons.toggleSubscription();

      expect(clicked, isEmpty);
    });
  });
}

const String watchPageHtml = '''
  <ytd-masthead>
    <div id="end">
      <ytd-notification-topbar-button-renderer>
        <yt-icon-button id="button">
          <button id="button" aria-label="Notifications">🔔</button>
        </yt-icon-button>
      </ytd-notification-topbar-button-renderer>
    </div>
  </ytd-masthead>

  <ytd-page-manager>
    <ytd-search hidden>
      <ytd-channel-name>
        <yt-formatted-string class="ytd-channel-name">
          <a href="/@hiddenPageChannel">Hidden page's channel</a>
        </yt-formatted-string>
      </ytd-channel-name>
    </ytd-search>

    <ytd-watch-flexy>
      <ytd-watch-metadata>
        <div id="top-row">
          <div id="owner">
            <ytd-video-owner-renderer>
              <a href="/@dummyChannel">Avatar</a>
              <ytd-channel-name>
                <yt-formatted-string class="ytd-channel-name">
                  <a href="/@dummyChannel">dummyChannel</a>
                </yt-formatted-string>
              </ytd-channel-name>
            </ytd-video-owner-renderer>
            <div id="subscribe-button">
              <ytd-subscribe-button-renderer>
                <yt-smartimation>
                  <yt-button-shape>
                    <button aria-label="Subscribe to dummyChannel.">Subscribe</button>
                  </yt-button-shape>
                </yt-smartimation>
                <yt-animated-action>
                  <div id="notification-preference-button" invisible>
                    <ytd-subscription-notification-toggle-button-renderer-next>
                      <yt-button-shape>
                        <button aria-label="Current setting is personalized notifications.">Subscribed</button>
                      </yt-button-shape>
                    </ytd-subscription-notification-toggle-button-renderer-next>
                  </div>
                </yt-animated-action>
              </ytd-subscribe-button-renderer>
            </div>
          </div>

          <div id="actions">
            <ytd-menu-renderer>
              <div id="top-level-buttons-computed">
                <segmented-like-dislike-button-view-model>
                  <like-button-view-model>
                    <toggle-button-view-model>
                      <button-view-model>
                        <button aria-label="like this video">1K</button>
                      </button-view-model>
                    </toggle-button-view-model>
                  </like-button-view-model>
                  <dislike-button-view-model>
                    <toggle-button-view-model>
                      <button-view-model>
                        <button aria-label="Dislike this video">👎</button>
                      </button-view-model>
                    </toggle-button-view-model>
                  </dislike-button-view-model>
                </segmented-like-dislike-button-view-model>
                <yt-button-view-model>
                  <button-view-model>
                    <button aria-label="Share">Share</button>
                  </button-view-model>
                </yt-button-view-model>
              </div>
              <div id="flexible-item-buttons">
                <yt-button-view-model>
                  <button-view-model>
                    <button aria-label="Save to playlist">Save</button>
                  </button-view-model>
                </yt-button-view-model>
              </div>
              <yt-button-shape>
                <button aria-label="More actions">...</button>
              </yt-button-shape>
            </ytd-menu-renderer>
          </div>
        </div>

        <div id="description">
          <ytd-text-inline-expander id="description-inline-expander">
            <div id="snippet">A description.</div>
            <tp-yt-paper-button id="expand">...more</tp-yt-paper-button>
            <tp-yt-paper-button id="collapse" hidden>Show less</tp-yt-paper-button>
          </ytd-text-inline-expander>
        </div>
      </ytd-watch-metadata>

      <ytd-comments id="comments">
        <ytd-comment-simplebox-renderer>
          <div id="placeholder-area">
            <yt-formatted-string id="simplebox-placeholder">Add a comment...</yt-formatted-string>
          </div>
        </ytd-comment-simplebox-renderer>
      </ytd-comments>
    </ytd-watch-flexy>
  </ytd-page-manager>

  <ytd-popup-container></ytd-popup-container>
''';

const String unsubscribeDialogHtml = '''
  <tp-yt-paper-dialog>
    <yt-confirm-dialog-renderer>
      <yt-formatted-string id="text">Unsubscribe from dummyChannel?</yt-formatted-string>
      <div id="buttons">
        <yt-button-renderer id="cancel-button"><button>Cancel</button></yt-button-renderer>
        <yt-button-renderer id="confirm-button"><button>Unsubscribe</button></yt-button-renderer>
      </div>
    </yt-confirm-dialog-renderer>
  </tp-yt-paper-dialog>
''';
