import 'dart:async' show Timer;
import 'dart:js_interop'
    show FunctionToJSExportedDartFunction, StringToJSString;

import 'package:test/test.dart' show addTearDown;
import 'package:web/web.dart'
    show
        Element,
        Event,
        HTMLElement,
        HTMLVideoElement,
        KeyboardEvent,
        KeyboardEventInit,
        document;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart'
    show Keymap, SettingStorage;

/// Mounts [html] on the test page itself, rather than on a detached document,
/// so that it gets laid out (visibility checks) and can get focused.
HTMLElement mount(String html) {
  final HTMLElement fixture = document.createElement('div') as HTMLElement
    ..innerHTML = html.toJS;
  document.body!.appendChild(fixture);
  addTearDown(() => fixture.remove());
  return fixture;
}

Element find(String selectors) => document.querySelector(selectors)!;

/// Counts the clicks on [element].
///
/// The clicks' default actions are prevented, so that clicking on links
/// doesn't navigate away from the test page.
int Function() countClicks(Element element) {
  int clicks = 0;
  element.addEventListener(
    'click',
    ((Event event) {
      event.preventDefault();
      clicks++;
    }).toJS,
  );
  return () => clicks;
}

/// Simulates YouTube lazily rendering a popup into the `ytd-popup-container`
/// a little after [opener] is clicked.
void rendersPopupOnClick(Element opener, String popupHtml) =>
    opener.addEventListener(
      'click',
      ((Event _) {
        Timer(const Duration(milliseconds: 100), () {
          final HTMLElement popup = document.createElement('div') as HTMLElement
            ..innerHTML = popupHtml.toJS;
          find('ytd-popup-container').appendChild(popup.firstElementChild!);
        });
      }).toJS,
    );

/// A menu of the newer kind (`yt-sheet-view-model`).
String sheetMenu(List<String> labels) =>
    '''
  <tp-yt-iron-dropdown>
    <div id="contentWrapper">
      <yt-sheet-view-model>
        <yt-list-view-model>
          ${labels.map((String label) => '<yt-list-item-view-model><button>$label</button></yt-list-item-view-model>').join()}
        </yt-list-view-model>
      </yt-sheet-view-model>
    </div>
  </tp-yt-iron-dropdown>
''';

/// A menu of the older kind (`ytd-menu-popup-renderer`).
String legacyMenu(List<String> labels) =>
    '''
  <tp-yt-iron-dropdown>
    <div id="contentWrapper">
      <ytd-menu-popup-renderer>
        <tp-yt-paper-listbox id="items">
          ${labels.map((String label) => '<ytd-menu-service-item-renderer><tp-yt-paper-item><yt-formatted-string>$label</yt-formatted-string></tp-yt-paper-item></ytd-menu-service-item-renderer>').join()}
        </tp-yt-paper-listbox>
      </ytd-menu-popup-renderer>
    </div>
  </tp-yt-iron-dropdown>
''';

/// Records the labels of the popup menu items that get clicked.
List<String> recordMenuClicks() {
  final List<String> labels = <String>[];
  find('ytd-popup-container').addEventListener(
    'click',
    ((Event event) {
      labels.add((event.target! as Element).textContent!.trim());
    }).toJS,
  );
  return labels;
}

/// A `keydown` like the ones the browser dispatches.
KeyboardEvent keyDown(
  String key, {
  bool ctrl = false,
  bool alt = false,
  bool shift = false,
  bool meta = false,
  bool altGraph = false,
}) => KeyboardEvent(
  'keydown',
  KeyboardEventInit(
    key: key,
    ctrlKey: ctrl,
    altKey: alt,
    shiftKey: shift,
    metaKey: meta,
    modifierAltGraph: altGraph,
    bubbles: true,
    cancelable: true,
  ),
);

/// Keeps a setting in memory, like `chrome.storage.sync` would.
class FakeSettingStorage<T> implements SettingStorage<T> {
  T stored;
  final List<void Function(T)> _listeners = <void Function(T)>[];
  int saves = 0;
  Object? failure;

  FakeSettingStorage(this.stored);

  @override
  Future<T> load() async {
    if (failure != null) throw failure!;
    return stored;
  }

  @override
  Future<void> save(T value) async {
    if (failure != null) throw failure!;
    saves++;
    stored = value;
    // `chrome.storage.onChanged` also fires on the page that saved.
    changeTo(value);
  }

  @override
  void onChange(void Function(T value) listener) => _listeners.add(listener);

  /// Like a change made on another tab, or another device.
  void changeTo(T value) {
    stored = value;
    for (final void Function(T) listener in _listeners) {
      listener(value);
    }
  }
}

/// Keeps the shortcuts in memory.
class FakeShortcutStorage extends FakeSettingStorage<Keymap> {
  FakeShortcutStorage([Keymap? stored]) : super(stored ?? Keymap.defaults());
}

/// YouTube's "Unsubscribe from ...?" dialog.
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

/// A video page's player, with YouTube's own Autoplay among its buttons.
const String videoPlayerHtml = '''
  <div id="movie_player">
    <!-- Muted, which browsers let play without the user doing anything. -->
    <video muted></video>
    <div class="ytp-chrome-controls">
      <div class="ytp-right-controls">
        <div class="ytp-right-controls-left">
          <button class="ytp-button ytp-autonav-toggle">Autoplay</button>
          <button class="ytp-button ytp-subtitles-button">Subtitles</button>
        </div>
      </div>
    </div>
  </div>
''';

/// The Shorts' player, which YouTube moves to the Short on screen, with the
/// controls of that Short.
const String shortsPlayerHtml = '''
  <ytd-shorts>
    <ytd-reel-video-renderer>
      <div id="player-container">
        <div id="shorts-player"><video muted></video></div>
        <div class="player-controls">
          <ytd-shorts-player-controls>
            <div id="left-controls">
              <div id="play-pause-button-shape">
                <button class="yt-button yt-button-overlay">Pause</button>
              </div>
            </div>
            <div id="right-controls">
              <div id="fullscreen-button-shape">
                <button class="yt-button yt-button-overlay">Full screen</button>
              </div>
            </div>
          </ytd-shorts-player-controls>
        </div>
      </div>
    </ytd-reel-video-renderer>
  </ytd-shorts>
''';

/// Like YouTube loading a video into [video] and starting it. The video has
/// no source, so its events have to be dispatched by hand.
///
/// Without [loads], it's the video it already had that starts again.
void startPlaying(HTMLVideoElement video, {bool loads = true}) {
  if (loads) video.dispatchEvent(Event('loadstart'));
  video
    ..play()
    ..dispatchEvent(Event('playing'));
}
