import 'package:meta/meta.dart' show immutable;

import 'command.dart' show Command;
import 'shortcut.dart' show Shortcut;

/// A key press that triggers a command.
@immutable
class CommandMatch {
  final Command command;

  /// The command's shortcut, without the new tab modifier.
  final Shortcut shortcut;

  /// Whether the page should be opened in a new tab (see
  /// [Command.opensPage]).
  final bool inNewTab;

  const CommandMatch(this.command, this.shortcut, {this.inNewTab = false});
}

/// Why a shortcut can't be given to a command.
sealed class ShortcutProblem {
  const ShortcutProblem();
}

/// The shortcut, or its new tab version, is already used by [command].
class ShortcutTaken extends ShortcutProblem {
  final Command command;
  final bool inNewTab;

  const ShortcutTaken(this.command, {required this.inNewTab});
}

/// Commands that open pages can't use the new tab modifier themselves, since
/// it's what opens their page in a new tab.
class NewTabModifierReserved extends ShortcutProblem {
  const NewTabModifierReserved();
}

/// The shortcut of each command. Commands without one are turned off.
@immutable
class Keymap {
  final Map<Command, Shortcut?> _shortcuts;

  const Keymap._(this._shortcuts);

  Keymap.defaults()
    : this._(<Command, Shortcut?>{
        for (final Command command in Command.values)
          command: command.defaultShortcut,
      });

  Shortcut? operator [](Command command) => _shortcuts[command];

  bool isDefault(Command command) =>
      _shortcuts[command] == command.defaultShortcut;

  bool get isAllDefault => Command.values.every(isDefault);

  /// [shortcut] being `null` turns [command] off.
  Keymap withShortcut(Command command, Shortcut? shortcut) =>
      Keymap._(<Command, Shortcut?>{..._shortcuts, command: shortcut});

  Keymap reset(Command command) =>
      withShortcut(command, command.defaultShortcut);

  /// The key combinations that trigger [command] if given [shortcut].
  static List<(Shortcut, bool)> _triggers(
    Command command,
    Shortcut shortcut, {
    required bool isMac,
  }) => <(Shortcut, bool)>[
    (shortcut, false),
    if (command.opensPage) (shortcut.withNewTabModifier(isMac: isMac), true),
  ];

  /// The command [pressed] triggers, if any.
  CommandMatch? match(Shortcut pressed, {required bool isMac}) {
    // Exact matches first, then the new tab versions.
    for (final bool inNewTab in <bool>[false, true]) {
      for (final MapEntry<Command, Shortcut?>(
            key: Command command,
            value: Shortcut? shortcut,
          )
          in _shortcuts.entries) {
        if (shortcut == null) continue;
        for (final (Shortcut trigger, bool isNewTab) in _triggers(
          command,
          shortcut,
          isMac: isMac,
        )) {
          if (isNewTab == inNewTab && trigger == pressed) {
            return CommandMatch(command, shortcut, inNewTab: inNewTab);
          }
        }
      }
    }
    return null;
  }

  /// Why [command] can't have [shortcut], or `null` if it can.
  ShortcutProblem? problemWith(
    Command command,
    Shortcut shortcut, {
    required bool isMac,
  }) {
    if (command.opensPage && shortcut.hasNewTabModifier(isMac: isMac)) {
      return const NewTabModifierReserved();
    }

    final Set<Shortcut> wanted = <Shortcut>{
      for (final (Shortcut trigger, _) in _triggers(
        command,
        shortcut,
        isMac: isMac,
      ))
        trigger,
    };
    for (final MapEntry<Command, Shortcut?>(
          key: Command other,
          value: Shortcut? otherShortcut,
        )
        in _shortcuts.entries) {
      if (other == command || otherShortcut == null) continue;
      for (final (Shortcut trigger, bool inNewTab) in _triggers(
        other,
        otherShortcut,
        isMac: isMac,
      )) {
        if (wanted.contains(trigger)) {
          return ShortcutTaken(other, inNewTab: inNewTab);
        }
      }
    }
    return null;
  }

  /// Only the shortcuts that differ from the defaults, so that commands added
  /// later get their default shortcuts. Turned off commands are `null`.
  Map<String, Object?> toJson() => <String, Object?>{
    for (final Command command in Command.values)
      if (!isDefault(command)) command.id: _shortcuts[command]?.toJson(),
  };

  /// Ignores whatever it doesn't understand (e.g. commands that no longer
  /// exist), keeping the defaults for those.
  factory Keymap.fromJson(Object? json) {
    Keymap keymap = Keymap.defaults();
    if (json is! Map<String, Object?>) return keymap;

    for (final MapEntry<String, Object?>(key: String id, value: Object? value)
        in json.entries) {
      final Command? command = Command.byId(id);
      if (command == null) continue;

      if (value == null) {
        keymap = keymap.withShortcut(command, null);
      } else {
        final Shortcut? shortcut = Shortcut.fromJson(value);
        if (shortcut != null) keymap = keymap.withShortcut(command, shortcut);
      }
    }
    return keymap._withoutClashingDefaults();
  }

  /// Turns off the default shortcuts that are also one of the user's own
  /// (e.g. once a default changes), which would otherwise take it over.
  Keymap _withoutClashingDefaults() {
    final Set<Shortcut?> own = <Shortcut?>{
      for (final Command command in Command.values)
        if (!isDefault(command)) _shortcuts[command],
    }..remove(null);
    return Keymap._(<Command, Shortcut?>{
      for (final Command command in Command.values)
        command: isDefault(command) && own.contains(_shortcuts[command])
            ? null
            : _shortcuts[command],
    });
  }

  @override
  bool operator ==(Object other) =>
      other is Keymap &&
      Command.values.every(
        (Command command) => _shortcuts[command] == other._shortcuts[command],
      );

  @override
  int get hashCode => Object.hashAll(
    Command.values.map((Command command) => _shortcuts[command]),
  );
}
