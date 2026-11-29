import 'dart:async' show Future;
import 'dart:js_interop' show JSObject, JSPromiseToFuture;
import 'dart:js_interop_unsafe' show JSObjectUnsafeUtilExtension;

import 'package:web/web.dart' show Document, HTMLVideoElement;

/// Puts [video] in Picture-in-Picture, or takes whatever is in it out.
///
/// Firefox doesn't implement the Picture-in-Picture API (it has its own
/// Picture-in-Picture button instead), so this does nothing there.
Future<void> togglePictureInPicture(
  HTMLVideoElement? video,
  Document document,
) async {
  final bool supported =
      (document as JSObject).has('pictureInPictureEnabled') &&
      document.pictureInPictureEnabled;
  if (!supported) return;

  if (document.pictureInPictureElement != null) {
    await document.exitPictureInPicture().toDart;
  } else {
    await video?.requestPictureInPicture().toDart;
  }
}
