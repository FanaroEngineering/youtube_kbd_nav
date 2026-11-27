import 'dart:async' show Timer;
import 'dart:js_interop'
    show FunctionToJSExportedDartFunction, StringToJSString;

import 'package:test/test.dart' show addTearDown;
import 'package:web/web.dart' show Element, Event, HTMLElement, document;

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
