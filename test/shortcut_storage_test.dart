import 'dart:convert' show jsonDecode;
import 'dart:js_interop'
    show
        FunctionToJSExportedDartFunction,
        JSAny,
        JSFunction,
        JSFunctionUtilExtension,
        JSObject,
        JSString,
        JSStringToString,
        StringToJSString,
        globalContext;
import 'dart:js_interop_unsafe' show JSObjectUnsafeUtilExtension;

import 'package:test/test.dart'
    show
        equals,
        expect,
        group,
        isA,
        isNotNull,
        isNull,
        setUp,
        tearDown,
        test,
        throwsA;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart'
    show
        ChromeShortcutStorage,
        Command,
        Keymap,
        Shortcut,
        ShortcutStorageException;

/// A stand-in for the browser's `chrome` object, with only what
/// `chrome.storage.sync` needs.
///
/// The storage reaches for the global `chrome`, which the tests replace with
/// it.
class FakeChrome {
  final JSObject chrome = JSObject();
  final JSObject _data = JSObject();
  final List<JSFunction> _listeners = <JSFunction>[];

  /// Makes the next calls fail, like `chrome.runtime.lastError` does.
  String? error;

  FakeChrome() {
    final JSObject sync = JSObject()
      ..['get'] = ((JSString key, JSFunction callback) {
        final JSObject items = JSObject();
        if (_data.has(key.toDart)) items[key.toDart] = _data[key.toDart];
        _call(callback, items);
      }).toJS
      ..['set'] = ((JSObject items, JSFunction callback) {
        final JSAny? newValue = items['shortcuts'];
        _data['shortcuts'] = newValue;
        _call(callback);
        notify('sync', newValue);
      }).toJS;
    chrome
      ..['storage'] = (JSObject()
        ..['sync'] = sync
        ..['onChanged'] = (JSObject()
          ..['addListener'] = ((JSFunction listener) {
            _listeners.add(listener);
          }).toJS))
      ..['runtime'] = JSObject();
  }

  JSAny? get stored => _data['shortcuts'];

  set stored(JSAny? value) => _data['shortcuts'] = value;

  void _call(JSFunction callback, [JSAny? argument]) {
    final JSObject runtime = chrome['runtime']! as JSObject;
    if (error != null) {
      runtime['lastError'] = JSObject()..['message'] = error!.toJS;
    }
    callback.callAsFunction(null, argument);
    runtime['lastError'] = null;
  }

  void notify(String area, JSAny? newValue) {
    final JSObject changes = JSObject()
      ..['shortcuts'] = (JSObject()..['newValue'] = newValue);
    for (final JSFunction listener in _listeners) {
      listener.callAsFunction(null, changes, area.toJS);
    }
  }
}

void main() {
  // The test page's own, which isn't an extension page's.
  final JSAny? browserChrome = globalContext['chrome'];

  late FakeChrome fake;
  late ChromeShortcutStorage storage;

  setUp(() {
    fake = FakeChrome();
    globalContext['chrome'] = fake.chrome;
    storage = ChromeShortcutStorage.available()!;
  });

  tearDown(() => globalContext['chrome'] = browserChrome);

  group('Availability |', () {
    test('Not outside of the extension', () {
      globalContext['chrome'] = browserChrome;
      expect(ChromeShortcutStorage.available(), isNull);

      globalContext['chrome'] = JSObject();
      expect(ChromeShortcutStorage.available(), isNull);

      globalContext['chrome'] = JSObject()..['storage'] = JSObject();
      expect(ChromeShortcutStorage.available(), isNull);

      globalContext['chrome'] = null;
      expect(ChromeShortcutStorage.available(), isNull);
    });

    test('Inside of it', () {
      expect(ChromeShortcutStorage.available(), isNotNull);
    });
  });

  group('Loading & Saving |', () {
    test('The defaults when nothing was saved', () async {
      expect(await storage.load(), Keymap.defaults());
    });

    test('Saved shortcuts get loaded back', () async {
      final Keymap keymap = Keymap.defaults()
          .withShortcut(Command.like, const Shortcut('k', ctrl: true))
          .withShortcut(Command.dislike, null);

      await storage.save(keymap);

      expect(await storage.load(), keymap);
      expect(
        jsonDecode((fake.stored! as JSString).toDart),
        equals(<String, Object?>{
          'like': <String, Object?>{'key': 'k', 'ctrl': true},
          'dislike': null,
        }),
      );
    });

    test('The defaults when what was saved is broken', () async {
      fake.stored = '{ not json'.toJS;

      expect(await storage.load(), Keymap.defaults());
    });

    test('Errors', () async {
      fake.error = 'QUOTA_BYTES_PER_ITEM quota exceeded';

      expect(storage.load(), throwsA(isA<ShortcutStorageException>()));
      expect(
        storage.save(Keymap.defaults()),
        throwsA(isA<ShortcutStorageException>()),
      );
    });
  });

  group('Changes |', () {
    test('Get reported', () async {
      final List<Keymap> changes = <Keymap>[];
      storage.onChange(changes.add);
      final Keymap keymap = Keymap.defaults().withShortcut(
        Command.home,
        const Shortcut('g'),
      );

      await storage.save(keymap);

      expect(changes, equals(<Keymap>[keymap]));
    });

    test('Only those of the synced storage', () {
      final List<Keymap> changes = <Keymap>[];
      storage.onChange(changes.add);

      fake.notify('local', '{}'.toJS);

      expect(changes, equals(<Keymap>[]));
    });
  });
}
