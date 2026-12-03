import 'dart:async' show Future;

import 'package:test/test.dart'
    show contains, expect, group, isNull, setUp, tearDown, test;
import 'package:web/web.dart'
    show Element, HTMLElement, HTMLInputElement, document;
import 'package:youtube_kbd_nav/src/utils/dom.dart';
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart'
    show Command, Keymap, OptionsPage, Shortcut;

import 'utils.dart';

void main() {
  late HTMLElement root;
  late FakeShortcutStorage storage;
  late FakeSettingStorage<bool> autoplayStorage;
  late FakeSettingStorage<bool> decorationStorage;

  Future<void> open({bool isMac = false, bool withStorage = true}) async {
    root = mount('<main></main>').querySelector('main')! as HTMLElement;
    await OptionsPage(
      root,
      storage: withStorage ? storage : null,
      autoplayStorage: withStorage ? autoplayStorage : null,
      playerDecorationStorage: withStorage ? decorationStorage : null,
      isMac: isMac,
    ).start();
  }

  HTMLInputElement autoplayCheckbox() =>
      root.querySelector('#autoplay')! as HTMLInputElement;

  HTMLInputElement decorationCheckbox() =>
      root.querySelector('#player-decoration')! as HTMLInputElement;

  Element row(Command command) =>
      root.querySelector('[data-command="${command.id}"]')!;

  HTMLElement buttonOf(Command command, String className) =>
      row(command).querySelector('.$className')! as HTMLElement;

  String shortcutText(Command command) =>
      buttonOf(command, 'shortcut').textContent!;

  String status() => root.querySelector('#status')!.textContent!;

  void press(
    String key, {
    bool ctrl = false,
    bool shift = false,
    bool meta = false,
  }) => (document.activeElement ?? document.body!).dispatchEvent(
    keyDown(key, ctrl: ctrl, shift: shift, meta: meta),
  );

  /// Lets the saving finish.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    storage = FakeShortcutStorage();
    autoplayStorage = FakeSettingStorage<bool>(true);
    decorationStorage = FakeSettingStorage<bool>(false);
  });

  // The page listens to the document's key presses, and the document outlives
  // each test, so recording is never left on.
  tearDown(() => press('Escape'));

  group('Showing |', () {
    test('Every command, with its shortcut', () async {
      await open();

      for (final Command command in Command.values) {
        expect(row(command).textContent, contains(command.label));
        expect(
          shortcutText(command),
          command.defaultShortcut.label(isMac: false),
        );
      }
      expect(shortcutText(Command.addToWatchLater), 'Ctrl + Y');
    });

    test('The saved shortcuts', () async {
      storage.stored = Keymap.defaults()
          .withShortcut(Command.like, const Shortcut('k'))
          .withShortcut(Command.dislike, null);

      await open();

      expect(shortcutText(Command.like), 'K');
      expect(shortcutText(Command.dislike), 'Off');
    });

    test('Mac symbols', () async {
      await open(isMac: true);

      expect(root.textContent, contains('with ⌘'));
    });
  });

  group('Changing |', () {
    test('Click, then press the new keys', () async {
      await open();

      buttonOf(Command.like, 'shortcut').click();
      expect(shortcutText(Command.like), contains('Press the new keys'));

      // Modifiers alone keep it waiting for the rest.
      press('Control', ctrl: true);
      expect(shortcutText(Command.like), contains('Press the new keys'));

      press('k', ctrl: true);
      await settle();

      expect(shortcutText(Command.like), 'Ctrl + K');
      expect(storage.stored[Command.like], const Shortcut('k', ctrl: true));
      expect(status(), contains('is now Ctrl + K'));
      expect(document.activeElement, buttonOf(Command.like, 'shortcut'));
    });

    test('Esc cancels', () async {
      await open();

      buttonOf(Command.like, 'shortcut').click();
      press('Escape');
      await settle();

      expect(shortcutText(Command.like), 'Shift + V');
      expect(storage.saves, 0);
    });

    test('Shortcuts already in use are refused', () async {
      await open();

      buttonOf(Command.like, 'shortcut').click();
      press('Z', shift: true);
      await settle();

      expect(status(), contains('already used to “Select the next thumbnail”'));
      expect(storage.saves, 0);
      // Still waiting for other keys.
      press('k');
      await settle();
      expect(storage.stored[Command.like], const Shortcut('k'));
    });

    test('Pages can\'t use the new tab modifier', () async {
      await open();

      buttonOf(Command.home, 'shortcut').click();
      press('g', ctrl: true);
      await settle();

      expect(status(), contains('Ctrl is what opens the page in a new tab'));
      expect(storage.saves, 0);
    });

    test('Turning off, and resetting', () async {
      await open();
      expect(row(Command.like).querySelector('.reset'), isNull);

      buttonOf(Command.like, 'turn-off').click();
      await settle();

      expect(shortcutText(Command.like), 'Off');
      expect(storage.stored[Command.like], isNull);
      expect(row(Command.like).querySelector('.turn-off'), isNull);

      buttonOf(Command.like, 'reset').click();
      await settle();

      expect(shortcutText(Command.like), 'Shift + V');
      expect(storage.stored.isAllDefault, true);
    });

    test('Resetting everything', () async {
      storage.stored = Keymap.defaults()
          .withShortcut(Command.like, const Shortcut('k'))
          .withShortcut(Command.home, null);
      await open();

      (root.querySelector('#reset-all')! as HTMLElement).click();
      await settle();

      expect(storage.stored.isAllDefault, true);
      expect(shortcutText(Command.like), 'Shift + V');
      expect(shortcutText(Command.home), 'Q');
    });

    test('Follows changes made elsewhere', () async {
      await open();

      storage.changeTo(
        Keymap.defaults().withShortcut(Command.like, const Shortcut('l')),
      );

      expect(shortcutText(Command.like), 'L');
    });

    test('Saving errors are shown', () async {
      await open();
      storage.failure = 'Quota exceeded';

      buttonOf(Command.like, 'turn-off').click();
      await settle();

      expect(
        status(),
        contains("Couldn't save your shortcuts: Quota exceeded"),
      );
    });
  });

  group('Autoplay when opening videos |', () {
    test('On by default, as on YouTube', () async {
      await open();

      expect(autoplayCheckbox().checked, true);
      expect(
        root.querySelector('label.setting')!.textContent,
        'Autoplay videos when opening them',
      );
    });

    test('Turned off, and back on', () async {
      await open();

      autoplayCheckbox().click();
      await settle();
      expect(autoplayStorage.stored, false);
      expect(status(), 'Videos no longer autoplay when you open them.');

      autoplayCheckbox().click();
      await settle();
      expect(autoplayStorage.stored, true);
      expect(status(), 'Videos autoplay again when you open them.');
    });

    test('Follows changes made elsewhere, e.g. in the player', () async {
      autoplayStorage.stored = false;
      await open();
      expect(autoplayCheckbox().checked, false);

      autoplayStorage.changeTo(true);
      expect(autoplayCheckbox().checked, true);
    });

    test('Saving errors are shown', () async {
      await open();
      autoplayStorage.failure = 'Quota exceeded';

      autoplayCheckbox().click();
      await settle();

      expect(status(), contains("Couldn't save your settings: Quota exceeded"));
      expect(autoplayCheckbox().checked, true, reason: 'still on');
    });
  });

  group('Showing whether the player has the focus |', () {
    test('Off by default, below autoplay', () async {
      await open();

      expect(decorationCheckbox().checked, false);
      expect(
        root
            .queryAll('label.setting')
            .map((Element label) => label.textContent),
        <String>[
          'Autoplay videos when opening them',
          'Show whether the player has the focus',
        ],
      );
      expect(
        decorationCheckbox().getAttribute('aria-describedby'),
        'player-decoration-hint',
      );
      expect(
        root.querySelector('#player-decoration-hint')!.textContent,
        contains('red while the player has the focus'),
      );
    });

    test('Turned on, and back off, apart from autoplay', () async {
      await open();

      decorationCheckbox().click();
      await settle();
      expect(decorationStorage.stored, true);
      expect(autoplayStorage.saves, 0);
      expect(autoplayCheckbox().checked, true);
      expect(status(), 'The player now shows whether it has the focus.');

      decorationCheckbox().click();
      await settle();
      expect(decorationStorage.stored, false);
      expect(status(), 'The player no longer shows whether it has the focus.');
    });

    test('Follows changes made elsewhere', () async {
      decorationStorage.stored = true;
      await open();
      expect(decorationCheckbox().checked, true);

      decorationStorage.changeTo(false);
      expect(decorationCheckbox().checked, false);
    });

    test("Off while it can't be loaded, as on YouTube's tabs", () async {
      decorationStorage
        ..stored = true
        ..failure = 'Unavailable';
      await open();

      expect(decorationCheckbox().checked, false);
    });

    test('Saving errors are shown', () async {
      await open();
      decorationStorage.failure = 'Quota exceeded';

      decorationCheckbox().click();
      await settle();

      expect(status(), contains("Couldn't save your settings: Quota exceeded"));
      expect(decorationCheckbox().checked, false, reason: 'still off');
    });
  });

  test('Without storage, the settings can only be looked at', () async {
    await open(withStorage: false);

    expect(autoplayCheckbox().disabled, true);
    expect(decorationCheckbox().disabled, true);
    expect(buttonOf(Command.like, 'shortcut').hasAttribute('disabled'), true);
    expect(row(Command.like).querySelector('.turn-off'), isNull);
    expect(status(), contains("can't be changed"));
    expect(document.queryAll('#reset-all[disabled]').length, 1);
  });
}
