import 'dart:async' show Completer, Future;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:js_interop'
    show
        FunctionToJSExportedDartFunction,
        JS,
        JSAny,
        NullableObjectUtilExtension,
        JSFunction,
        JSObject,
        JSString,
        JSStringToString,
        StringToJSString;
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
///
/// The browser's APIs are reached through their full paths (e.g.
/// `chrome.storage.sync.get`), so that the compiled code spells them out: the
/// Chrome Web Store's review looks for them to tell whether the `storage`
/// permission is used.
class ChromeShortcutStorage implements ShortcutStorage {
  static const String _storageKey = 'shortcuts';

  const ChromeShortcutStorage._();

  /// The extension's storage, or `null` outside of the extension (e.g. in
  /// tests), where there's no `chrome.storage`.
  static ChromeShortcutStorage? available() {
    final JSAny? chrome = _chrome;
    if (chrome == null || !chrome.isA<JSObject>()) return null;

    final JSAny? storage = _chromeStorage;
    if (storage == null ||
        !storage.isA<JSObject>() ||
        !(storage as JSObject).has('sync')) {
      return null;
    }

    return const ChromeShortcutStorage._();
  }

  /// The error of the last call, if it failed.
  String? get _lastError {
    final JSAny? runtime = _chromeRuntime;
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
    _getSynced(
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
    _setSynced(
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
  void onChange(void Function(Keymap keymap) listener) => _onStorageChanged(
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

@JS('chrome')
external JSAny? get _chrome;

// Only reached once `chrome` is known to be there.

@JS('chrome.storage')
external JSAny? get _chromeStorage;

@JS('chrome.runtime')
external JSAny? get _chromeRuntime;

// Only reached once `chrome.storage.sync` is known to be there.

@JS('chrome.storage.sync.get')
external void _getSynced(JSString key, JSFunction callback);

@JS('chrome.storage.sync.set')
external void _setSynced(JSObject items, JSFunction callback);

@JS('chrome.storage.onChanged.addListener')
external void _onStorageChanged(JSFunction listener);
