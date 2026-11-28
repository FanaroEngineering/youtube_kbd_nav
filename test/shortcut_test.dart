import 'package:test/test.dart' show equals, expect, group, isNull, test;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Shortcut;

import 'utils.dart';

void main() {
  group('From Key Presses |', () {
    test('A plain key', () {
      expect(Shortcut.fromEvent(keyDown('z')), const Shortcut('z'));
    });

    test('With modifiers', () {
      expect(
        Shortcut.fromEvent(keyDown('y', ctrl: true)),
        const Shortcut('y', ctrl: true),
      );
      expect(
        Shortcut.fromEvent(keyDown('.', meta: true)),
        const Shortcut('.', meta: true),
      );
    });

    test('Shift is part of printable keys, e.g. `Y`', () {
      expect(
        Shortcut.fromEvent(keyDown('Y', shift: true)),
        const Shortcut('Y'),
      );
    });

    test('Shift still counts for the other keys, e.g. `Enter`', () {
      expect(
        Shortcut.fromEvent(keyDown('Enter', shift: true)),
        const Shortcut('Enter', shift: true),
      );
    });

    test('AltGr (reported as Ctrl + Alt) types characters, e.g. `\\`', () {
      expect(
        Shortcut.fromEvent(
          keyDown(r'\', ctrl: true, alt: true, altGraph: true),
        ),
        const Shortcut(r'\'),
      );
    });

    test('Modifiers alone aren\'t shortcuts', () {
      for (final String key in <String>['Control', 'Shift', 'Alt', 'Meta']) {
        expect(Shortcut.fromEvent(keyDown(key)), isNull, reason: key);
      }
    });
  });

  group('Labels |', () {
    test('Letters are capitalized', () {
      expect(const Shortcut('z').label(isMac: false), 'Z');
    });

    test('Modifiers come first', () {
      expect(
        const Shortcut('y', ctrl: true, alt: true).label(isMac: false),
        'Ctrl + Alt + Y',
      );
    });

    test('Mac symbols', () {
      expect(
        const Shortcut('.', meta: true, alt: true).label(isMac: true),
        '⌥ + ⌘ + .',
      );
    });

    test('Upper case letters show their Shift', () {
      expect(const Shortcut('Y').label(isMac: false), 'Shift + Y');
    });

    test('Named keys', () {
      expect(const Shortcut(' ').label(isMac: false), 'Space');
      expect(const Shortcut('ArrowUp').label(isMac: false), '↑');
      expect(
        const Shortcut('Enter', shift: true).label(isMac: false),
        'Shift + Enter',
      );
    });
  });

  group('New Tab Modifier |', () {
    test('Ctrl, or ⌘ on Macs', () {
      expect(
        const Shortcut('q').withNewTabModifier(isMac: false),
        const Shortcut('q', ctrl: true),
      );
      expect(
        const Shortcut('q').withNewTabModifier(isMac: true),
        const Shortcut('q', meta: true),
      );
      expect(
        const Shortcut('q', ctrl: true).hasNewTabModifier(isMac: true),
        false,
      );
    });
  });

  group('JSON |', () {
    test('Round trip', () {
      const Shortcut shortcut = Shortcut('Enter', ctrl: true, shift: true);

      expect(
        shortcut.toJson(),
        equals(<String, Object>{'key': 'Enter', 'ctrl': true, 'shift': true}),
      );
      expect(Shortcut.fromJson(shortcut.toJson()), shortcut);
    });

    test('Invalid shortcuts', () {
      for (final Object? json in <Object?>[
        null,
        'z',
        <String, Object?>{},
        <String, Object?>{'key': ''},
        <String, Object?>{'key': 'Shift'},
        <String, Object?>{'key': 42},
      ]) {
        expect(Shortcut.fromJson(json), isNull, reason: '$json');
      }
    });
  });
}
