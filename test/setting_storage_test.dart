import 'dart:convert' show jsonDecode;
import 'dart:js_interop'
    show
        BoolToJSBoolean,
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
        ChromeSettingStorage,
        Command,
        Keymap,
        Shortcut,
        SettingStorageException;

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
        final String key = const <String>[
          'shortcuts',
          'autoplay',
          'playerDecoration',
        ].firstWhere(items.has);
        final JSAny? newValue = items[key];
        _data[key] = newValue;
        _call(callback);
        notify('sync', newValue, key: key);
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

  JSAny? stored([String key = 'shortcuts']) => _data[key];

  void store(JSAny? value, [String key = 'shortcuts']) => _data[key] = value;

  void _call(JSFunction callback, [JSAny? argument]) {
    final JSObject runtime = chrome['runtime']! as JSObject;
    if (error != null) {
      runtime['lastError'] = JSObject()..['message'] = error!.toJS;
    }
    callback.callAsFunction(null, argument);
    runtime['lastError'] = null;
  }

  void notify(String area, JSAny? newValue, {String key = 'shortcuts'}) {
    final JSObject changes = JSObject()
      ..[key] = (JSObject()..['newValue'] = newValue);
    for (final JSFunction listener in _listeners) {
      listener.callAsFunction(null, changes, area.toJS);
    }
  }
}

void main() {
  // The test page's own, which isn't an extension page's.
  final JSAny? browserChrome = globalContext['chrome'];

  late FakeChrome fake;
  late ChromeSettingStorage<Keymap> storage;

  setUp(() {
    fake = FakeChrome();
    globalContext['chrome'] = fake.chrome;
    storage = ChromeSettingStorage.shortcuts()!;
  });

  tearDown(() => globalContext['chrome'] = browserChrome);

  group('Availability |', () {
    test('Not outside of the extension', () {
      for (final JSAny? chrome in <JSAny?>[
        browserChrome,
        JSObject(),
        JSObject()..['storage'] = JSObject(),
        null,
      ]) {
        globalContext['chrome'] = chrome;
        expect(ChromeSettingStorage.shortcuts(), isNull);
        expect(ChromeSettingStorage.autoplay(), isNull);
        expect(ChromeSettingStorage.playerDecoration(), isNull);
      }
    });

    test('Inside of it', () {
      expect(ChromeSettingStorage.shortcuts(), isNotNull);
      expect(ChromeSettingStorage.autoplay(), isNotNull);
      expect(ChromeSettingStorage.playerDecoration(), isNotNull);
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
        jsonDecode((fake.stored()! as JSString).toDart),
        equals(<String, Object?>{
          'like': <String, Object?>{'key': 'k', 'ctrl': true},
          'dislike': null,
        }),
      );
    });

    test('The defaults when what was saved is broken', () async {
      fake.store('{ not json'.toJS);

      expect(await storage.load(), Keymap.defaults());
    });

    test('Errors', () async {
      fake.error = 'QUOTA_BYTES_PER_ITEM quota exceeded';

      expect(storage.load(), throwsA(isA<SettingStorageException>()));
      expect(
        storage.save(Keymap.defaults()),
        throwsA(isA<SettingStorageException>()),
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
  group('Autoplay |', () {
    late ChromeSettingStorage<bool> autoplay;

    setUp(() => autoplay = ChromeSettingStorage.autoplay()!);

    test('On by default, as on YouTube', () async {
      expect(await autoplay.load(), true);

      fake.store('broken'.toJS, 'autoplay');
      expect(await autoplay.load(), true);
    });

    test('Turned off, and back on', () async {
      final List<bool> changes = <bool>[];
      autoplay.onChange(changes.add);

      await autoplay.save(false);
      expect(await autoplay.load(), false);
      expect(fake.stored('autoplay'), false.toJS);

      await autoplay.save(true);
      expect(await autoplay.load(), true);
      expect(changes, equals(<bool>[false, true]));
    });

    test('Kept apart from the shortcuts', () async {
      final List<Keymap> shortcutChanges = <Keymap>[];
      storage.onChange(shortcutChanges.add);

      await autoplay.save(false);

      expect(shortcutChanges, equals(<Keymap>[]));
      expect(await storage.load(), Keymap.defaults());
    });
  });

  group('Player decoration |', () {
    late ChromeSettingStorage<bool> decoration;

    setUp(() => decoration = ChromeSettingStorage.playerDecoration()!);

    test('Off by default', () async {
      expect(await decoration.load(), false);

      fake.store('broken'.toJS, 'playerDecoration');
      expect(await decoration.load(), false);
    });

    test('Turned on, and back off', () async {
      final List<bool> changes = <bool>[];
      decoration.onChange(changes.add);

      await decoration.save(true);
      expect(await decoration.load(), true);
      expect(fake.stored('playerDecoration'), true.toJS);

      await decoration.save(false);
      expect(await decoration.load(), false);
      expect(changes, equals(<bool>[true, false]));
    });

    test('Kept apart from autoplay', () async {
      final ChromeSettingStorage<bool> autoplay =
          ChromeSettingStorage.autoplay()!;
      final List<bool> autoplayChanges = <bool>[];
      autoplay.onChange(autoplayChanges.add);

      await decoration.save(true);
      await decoration.save(false);

      expect(autoplayChanges, equals(<bool>[]));
      expect(await autoplay.load(), true);
    });
  });
}
