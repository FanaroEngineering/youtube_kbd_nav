import 'package:test/test.dart'
    show equals, expect, group, isA, isEmpty, isNull, predicate, test;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart'
    show
        Command,
        CommandMatch,
        Keymap,
        NewTabModifierReserved,
        Shortcut,
        ShortcutTaken;

void main() {
  final Keymap defaults = Keymap.defaults();

  Command? commandFor(Shortcut pressed, {bool isMac = false, Keymap? keymap}) =>
      (keymap ?? defaults).match(pressed, isMac: isMac)?.command;

  group('Defaults |', () {
    test('The default shortcuts', () {
      final Map<Shortcut, Command> previous = <Shortcut, Command>{
        const Shortcut('/', ctrl: true): Command.toggleExtension,
        // Were z and x, which other extensions use too (e.g. Video Speed
        // Controller).
        const Shortcut('Z'): Command.nextThumbnail,
        const Shortcut('X'): Command.previousThumbnail,
        const Shortcut('Enter'): Command.openThumbnail,
        const Shortcut('q'): Command.home,
        const Shortcut('h'): Command.history,
        const Shortcut('.'): Command.watchLater,
        // Was e, which other extensions use too (e.g. Video Speed Controller).
        const Shortcut('u'): Command.subscribe,
        // Were v, = and w.
        const Shortcut('V'): Command.like,
        const Shortcut('n'): Command.dislike,
        const Shortcut('y'): Command.notifications,
        const Shortcut('y', ctrl: true): Command.addToWatchLater,
        const Shortcut('b'): Command.copyShortLink,
        const Shortcut('[', ctrl: true): Command.commentBox,
        const Shortcut(']', ctrl: true): Command.description,
        const Shortcut(';'): Command.thumbnailChannel,
        const Shortcut('+'): Command.videoChannel,
        const Shortcut(r'\'): Command.playerFocus,
        const Shortcut('W'): Command.pictureInPicture,
        // New ones.
        const Shortcut(' '): Command.shortsPlayback,
      };

      previous.forEach((Shortcut shortcut, Command command) {
        expect(commandFor(shortcut), command, reason: '$shortcut');
      });
      expect(previous.length, Command.values.length);
    });

    test('No conflicts between the defaults', () {
      for (final bool isMac in <bool>[false, true]) {
        for (final Command command in Command.values) {
          expect(
            defaults.problemWith(
              command,
              command.defaultShortcut,
              isMac: isMac,
            ),
            isNull,
            reason: '$command (isMac: $isMac)',
          );
        }
      }
    });
  });

  group('Matching |', () {
    test('Pages open in a new tab with Ctrl', () {
      final CommandMatch match = defaults.match(
        const Shortcut('q', ctrl: true),
        isMac: false,
      )!;

      expect(match.command, Command.home);
      expect(match.inNewTab, true);
      expect(match.shortcut, const Shortcut('q'));
      expect(
        defaults.match(const Shortcut('q'), isMac: false)!.inNewTab,
        false,
      );
    });

    test('…and with ⌘ on Macs', () {
      expect(
        defaults.match(const Shortcut('q', meta: true), isMac: true)!.inNewTab,
        true,
      );
      expect(commandFor(const Shortcut('q', ctrl: true), isMac: true), isNull);
    });

    test('Other modifiers don\'t match, e.g. ⌘ + ⇧ + V isn\'t a like', () {
      expect(commandFor(const Shortcut('V', meta: true), isMac: true), isNull);
      for (final String key in <String>['v', '=', 'w']) {
        expect(commandFor(Shortcut(key)), isNull, reason: '$key without Shift');
      }
      expect(commandFor(const Shortcut('Z', ctrl: true)), isNull);
      expect(commandFor(const Shortcut('z')), isNull, reason: 'without Shift');
    });

    test('Customized and turned off shortcuts', () {
      final Keymap keymap = defaults
          .withShortcut(Command.like, const Shortcut('k', alt: true))
          .withShortcut(Command.dislike, null);

      expect(
        commandFor(const Shortcut('k', alt: true), keymap: keymap),
        Command.like,
      );
      expect(commandFor(const Shortcut('V'), keymap: keymap), isNull);
      expect(commandFor(const Shortcut('n'), keymap: keymap), isNull);
    });
  });

  group('Changing |', () {
    test('Reset', () {
      final Keymap keymap = defaults.withShortcut(Command.like, null);

      expect(keymap.isDefault(Command.like), false);
      expect(keymap.isAllDefault, false);
      expect(keymap.reset(Command.like), defaults);
      expect(keymap.reset(Command.like).isAllDefault, true);
    });

    test('Taken shortcuts', () {
      expect(
        defaults.problemWith(Command.like, const Shortcut('Z'), isMac: false),
        isA<ShortcutTaken>().having(
          (ShortcutTaken taken) => taken.command,
          'command',
          Command.nextThumbnail,
        ),
      );
    });

    test('Taken by another command\'s new tab version', () {
      expect(
        defaults.problemWith(
          Command.like,
          const Shortcut('h', ctrl: true),
          isMac: false,
        ),
        predicate(
          (Object? problem) =>
              problem is ShortcutTaken &&
              problem.command == Command.history &&
              problem.inNewTab,
        ),
      );
    });

    test('A new tab version taking another command\'s shortcut', () {
      expect(
        defaults.problemWith(Command.home, const Shortcut('['), isMac: false),
        predicate(
          (Object? problem) =>
              problem is ShortcutTaken && problem.command == Command.commentBox,
        ),
      );
    });

    test('Pages can\'t use the new tab modifier', () {
      expect(
        defaults.problemWith(
          Command.home,
          const Shortcut('k', ctrl: true),
          isMac: false,
        ),
        isA<NewTabModifierReserved>(),
      );
      // Ctrl is fine on Macs, where it's ⌘ that opens new tabs.
      expect(
        defaults.problemWith(
          Command.home,
          const Shortcut('k', ctrl: true),
          isMac: true,
        ),
        isNull,
      );
    });

    test('A command keeping its own shortcut is fine', () {
      expect(
        defaults.problemWith(Command.like, const Shortcut('V'), isMac: false),
        isNull,
      );
    });
  });

  group('JSON |', () {
    test('Only what differs from the defaults', () {
      expect(defaults.toJson(), isEmpty);
      expect(
        defaults
            .withShortcut(Command.like, const Shortcut('k'))
            .withShortcut(Command.dislike, null)
            .toJson(),
        equals(<String, Object?>{
          'like': <String, Object>{'key': 'k'},
          'dislike': null,
        }),
      );
    });

    test('Round trip', () {
      final Keymap keymap = defaults
          .withShortcut(Command.home, const Shortcut('Home', shift: true))
          .withShortcut(Command.pictureInPicture, null);

      expect(Keymap.fromJson(keymap.toJson()), keymap);
    });

    test('Ignores what it doesn\'t understand', () {
      expect(Keymap.fromJson(null), defaults);
      expect(Keymap.fromJson('nope'), defaults);
      expect(
        Keymap.fromJson(<String, Object?>{
          'a-command-from-the-future': <String, Object>{'key': 'k'},
          'like': 'not a shortcut',
          'dislike': <String, Object>{'key': 'd'},
        }),
        defaults.withShortcut(Command.dislike, const Shortcut('d')),
      );
    });

    test("A default that's also one of the user's own shortcuts (e.g. once "
        'it changes) gives way to it', () {
      final Keymap keymap = Keymap.fromJson(<String, Object?>{
        'like': const Shortcut('Z').toJson(),
      });

      expect(commandFor(const Shortcut('Z'), keymap: keymap), Command.like);
      expect(keymap[Command.nextThumbnail], isNull, reason: 'turned off');
      expect(keymap[Command.previousThumbnail], const Shortcut('X'));
      expect(Keymap.fromJson(keymap.toJson()), keymap);
    });
  });
}
