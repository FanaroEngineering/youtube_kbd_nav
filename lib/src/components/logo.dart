import 'dart:js_interop'
    show
        JSAny,
        JSObject,
        JSString,
        JSStringToString,
        NullableObjectUtilExtension,
        StringToJSString,
        globalContext;
import 'dart:js_interop_unsafe' show JSObjectUnsafeUtilExtension;

import 'package:meta/meta.dart' show immutable;
import 'package:web/web.dart' show Element, HTMLImageElement, document;

/// The extension's logo, shown next to YouTube's while the extension is on.
@immutable
class Logo {
  static const String _id = 'youtube-kbd-nav-logo';

  /// `assets/favicon.svg`, which the build packages with the extension.
  static const String _file = 'favicon.svg';

  const Logo();

  /// Where YouTube's own logo is, at the start of the top bar.
  static Element? get _youtubeLogoDiv =>
      document.querySelector('ytd-masthead div#start') ??
      document.querySelector('div#start');

  static bool get canBeInserted => _youtubeLogoDiv != null;

  /// The logo's address inside the extension (e.g.
  /// `chrome-extension://<id>/favicon.svg`), or just its file name
  /// outside of it (e.g. in tests).
  static String get _url {
    final JSAny? chrome = globalContext['chrome'];
    if (chrome == null || !chrome.isA<JSObject>()) return _file;
    final JSAny? runtime = (chrome as JSObject)['runtime'];
    if (runtime == null || !(runtime as JSObject).has('getURL')) return _file;
    return runtime.callMethod<JSString>('getURL'.toJS, _file.toJS).toDart;
  }

  void _insert() {
    final Element? youtubeLogoDiv = _youtubeLogoDiv;
    if (youtubeLogoDiv == null) return;

    youtubeLogoDiv.appendChild(
      HTMLImageElement()
        ..id = _id
        ..src = _url
        ..alt = 'YouTube Kbd Nav is on'
        // The keyboard fills 532 of the image's 768 pixels in height, so it
        // shows up 24 pixels tall.
        ..width = 35
        ..height = 35
        // Clears YouTube's country code (e.g. `BR`), which overflows the
        // fixed width of YouTube's logo.
        ..style.marginLeft = '8px',
    );
  }

  void toggle() {
    final Element? extractedLogo = document.querySelector('#$_id');
    extractedLogo == null ? _insert() : extractedLogo.remove();
  }
}
