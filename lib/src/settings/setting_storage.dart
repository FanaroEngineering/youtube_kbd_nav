import 'dart:async' show Completer, Future;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:js_interop'
    show
        BoolToJSBoolean,
        FunctionToJSExportedDartFunction,
        JS,
        JSAny,
        JSBoolean,
        JSBooleanToBool,
        NullableObjectUtilExtension,
        JSFunction,
        JSObject,
        JSString,
        JSStringToString,
        StringToJSString;
import 'dart:js_interop_unsafe' show JSObjectUnsafeUtilExtension;

import '../shortcuts/keymap.dart' show Keymap;

/// Where one of the user's settings is kept, e.g. their shortcuts.
abstract interface class SettingStorage<T> {
  Future<T> load();

  Future<void> save(T value);

  /// Calls [listener] whenever the setting changes, e.g. from the options
  /// page, or on another device.
  void onChange(void Function(T value) listener);
}

/// Where the user's shortcuts are kept.
typedef ShortcutStorage = SettingStorage<Keymap>;

/// Where it's kept whether videos play by themselves when they're opened, as
/// they do on YouTube.
typedef AutoplayStorage = SettingStorage<bool>;

/// Where it's kept whether the players show whether they have the focus, with
/// a line along one of their sides.
typedef PlayerDecorationStorage = SettingStorage<bool>;

class SettingStorageException implements Exception {
  final String message;

  const SettingStorageException(this.message);

  @override
  String toString() => 'SettingStorageException: $message';
}

/// The browser's synced extension storage (`chrome.storage.sync`), which
/// follows the user across their devices, with each setting under its own
/// key.
///
/// Uses callbacks rather than promises, which work the same in Chrome and
/// Firefox.
///
/// The browser's APIs are reached through their full paths (e.g.
/// `chrome.storage.sync.get`), so that the compiled code spells them out: the
/// Chrome Web Store's review looks for them to tell whether the `storage`
/// permission is used.
class ChromeSettingStorage<T> implements SettingStorage<T> {
  final String _key;

  /// Turns what's stored into the setting, which is its default when nothing
  /// (or something broken) is stored.
  final T Function(JSAny? stored) _decode;

  final JSAny Function(T value) _encode;

  const ChromeSettingStorage._(this._key, this._decode, this._encode);

  /// The user's shortcuts, or `null` outside of the extension (e.g. in
  /// tests), where there's no `chrome.storage`.
  static ChromeSettingStorage<Keymap>? shortcuts() => _isAvailable
      ? const ChromeSettingStorage<Keymap>._(
          'shortcuts',
          _keymapFrom,
          _keymapToJs,
        )
      : null;

  /// Whether videos play by themselves when they're opened, or `null` outside
  /// of the extension.
  static ChromeSettingStorage<bool>? autoplay() => _isAvailable
      ? const ChromeSettingStorage<bool>._(
          'autoplay',
          _onUnlessTurnedOff,
          _boolToJs,
        )
      : null;

  /// Whether the players show whether they have the focus, which they don't
  /// until it's turned on, or `null` outside of the extension.
  static ChromeSettingStorage<bool>? playerDecoration() => _isAvailable
      ? const ChromeSettingStorage<bool>._(
          'playerDecoration',
          _offUnlessTurnedOn,
          _boolToJs,
        )
      : null;

  static bool get _isAvailable {
    final JSAny? chrome = _chrome;
    if (chrome == null || !chrome.isA<JSObject>()) return false;

    final JSAny? storage = _chromeStorage;
    return storage != null &&
        storage.isA<JSObject>() &&
        (storage as JSObject).has('sync');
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
  Future<T> load() {
    final Completer<T> completer = Completer<T>();
    _getSynced(
      _key.toJS,
      ((JSObject items) {
        final String? error = _lastError;
        if (error != null) {
          completer.completeError(SettingStorageException(error));
        } else {
          completer.complete(_decode(items[_key]));
        }
      }).toJS,
    );
    return completer.future;
  }

  @override
  Future<void> save(T value) {
    final Completer<void> completer = Completer<void>();
    final JSObject items = JSObject()..[_key] = _encode(value);
    _setSynced(
      items,
      (() {
        final String? error = _lastError;
        if (error != null) {
          completer.completeError(SettingStorageException(error));
        } else {
          completer.complete();
        }
      }).toJS,
    );
    return completer.future;
  }

  @override
  void onChange(void Function(T value) listener) => _onStorageChanged(
    ((JSObject changes, JSString area) {
      if (area.toDart != 'sync' || !changes.has(_key)) return;
      final JSObject change = changes[_key]! as JSObject;
      listener(_decode(change['newValue']));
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

  static JSAny _keymapToJs(Keymap keymap) => jsonEncode(keymap.toJson()).toJS;

  /// On unless turned off (e.g. videos play by themselves, as on YouTube).
  static bool _onUnlessTurnedOff(JSAny? stored) =>
      stored == null ||
      !stored.isA<JSBoolean>() ||
      (stored as JSBoolean).toDart;

  /// Off unless turned on (e.g. the players' decoration).
  static bool _offUnlessTurnedOn(JSAny? stored) =>
      stored != null && stored.isA<JSBoolean>() && (stored as JSBoolean).toDart;

  static JSAny _boolToJs(bool isOn) => isOn.toJS;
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
