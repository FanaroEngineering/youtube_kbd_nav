import 'dart:async' show Completer, Future;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:js_interop'
    show
        FunctionToJSExportedDartFunction,
        JSAny,
        NullableObjectUtilExtension,
        JSFunction,
        JSObject,
        JSString,
        JSStringToString,
        StringToJSString,
        globalContext;
import 'dart:js_interop_unsafe' show JSObjectUnsafeUtilExtension;

import 'keymap.dart' show Keymap;

/// Where the user's shortcuts are kept.
abstract interface class ShortcutStorage {
  Future<Keymap> load();

  Future<void> save(Keymap keymap);

  /// Calls [listener] whenever the shortcuts change, e.g. from the options
  /// page, or on another device.
  void onChange(void Function(Keymap keymap) listener);
}

class ShortcutStorageException implements Exception {
  final String message;

  const ShortcutStorageException(this.message);

  @override
  String toString() => 'ShortcutStorageException: $message';
}

/// The browser's synced extension storage (`chrome.storage.sync`), which
/// follows the user across their devices.
///
/// Uses callbacks rather than promises, which work the same in Chrome and
/// Firefox.
class ChromeShortcutStorage implements ShortcutStorage {
  static const String _storageKey = 'shortcuts';

  final JSObject _chrome;

  ChromeShortcutStorage._(this._chrome);

  /// The extension's storage, or `null` outside of the extension (e.g. in
  /// tests), where there's no `chrome.storage`.
  ///
  /// [chrome] replaces the browser's `chrome` object, for testing.
  static ChromeShortcutStorage? available({JSObject? chrome}) {
    final JSAny? candidate = chrome ?? globalContext['chrome'];
    if (candidate == null || !candidate.isA<JSObject>()) return null;

    final JSObject chromeObject = candidate as JSObject;
    final JSAny? storage = chromeObject['storage'];
    if (storage == null || !(storage as JSObject).has('sync')) return null;

    return ChromeShortcutStorage._(chromeObject);
  }

  JSObject get _storage => _chrome['storage']! as JSObject;

  _StorageArea get _sync => _storage['sync']! as _StorageArea;

  /// The error of the last call, if it failed.
  String? get _lastError {
    final JSAny? runtime = _chrome['runtime'];
    if (runtime == null) return null;
    final JSAny? error = (runtime as JSObject)['lastError'];
    if (error == null) return null;
    final JSAny? message = (error as JSObject)['message'];
    return message != null && message.isA<JSString>()
        ? (message as JSString).toDart
        : 'Unknown error';
  }

  @override
  Future<Keymap> load() {
    final Completer<Keymap> completer = Completer<Keymap>();
    _sync.get(
      _storageKey.toJS,
      ((JSObject items) {
        final String? error = _lastError;
        if (error != null) {
          completer.completeError(ShortcutStorageException(error));
        } else {
          completer.complete(_keymapFrom(items[_storageKey]));
        }
      }).toJS,
    );
    return completer.future;
  }

  @override
  Future<void> save(Keymap keymap) {
    final Completer<void> completer = Completer<void>();
    final JSObject items = JSObject()
      ..[_storageKey] = jsonEncode(keymap.toJson()).toJS;
    _sync.set(
      items,
      (() {
        final String? error = _lastError;
        if (error != null) {
          completer.completeError(ShortcutStorageException(error));
        } else {
          completer.complete();
        }
      }).toJS,
    );
    return completer.future;
  }

  @override
  void onChange(void Function(Keymap keymap) listener) =>
      (_storage['onChanged']! as _ChangeEvent).addListener(
        ((JSObject changes, JSString area) {
          if (area.toDart != 'sync' || !changes.has(_storageKey)) return;
          final JSObject change = changes[_storageKey]! as JSObject;
          listener(_keymapFrom(change['newValue']));
        }).toJS,
      );

  /// The shortcuts are stored as JSON. Anything else (e.g. nothing stored
  /// yet) means the defaults.
  static Keymap _keymapFrom(JSAny? stored) {
    if (stored == null || !stored.isA<JSString>()) return Keymap.defaults();
    try {
      return Keymap.fromJson(jsonDecode((stored as JSString).toDart));
    } on FormatException {
      return Keymap.defaults();
    }
  }
}

extension type _StorageArea._(JSObject _) implements JSObject {
  external void get(JSString key, JSFunction callback);
  external void set(JSObject items, JSFunction callback);
}

extension type _ChangeEvent._(JSObject _) implements JSObject {
  external void addListener(JSFunction listener);
}
