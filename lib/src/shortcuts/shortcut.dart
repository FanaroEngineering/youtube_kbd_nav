import 'package:meta/meta.dart' show immutable;
import 'package:web/web.dart' show KeyboardEvent;

/// A key combination, e.g. <kbd>Ctrl</kbd> + <kbd>y</kbd>.
///
/// [key] is the `KeyboardEvent.key` it's pressed with, so it already includes
/// <kbd>Shift</kbd> for printable characters (e.g. `Y` instead of `y`, or `?`
/// instead of `/` on some keyboards), and [shift] only matters for the other
/// keys (e.g. `Enter`).
@immutable
class Shortcut {
  final String key;
  final bool ctrl, alt, shift, meta;

  const Shortcut(
    this.key, {
    this.ctrl = false,
    this.alt = false,
    this.shift = false,
    this.meta = false,
  });

  /// Keys that can't be shortcuts on their own.
  static const Set<String> _unusableKeys = <String>{
    'Control',
    'Alt',
    'AltGraph',
    'Shift',
    'Meta',
    'OS',
    'CapsLock',
    'Fn',
    'FnLock',
    'Dead',
    'Unidentified',
    'Process',
    'Compose',
  };

  /// The key combination being pressed in [event], or `null` if it's only a
  /// modifier (e.g. while still pressing <kbd>Ctrl</kbd>).
  static Shortcut? fromEvent(KeyboardEvent event) {
    final String key = event.key;
    if (_unusableKeys.contains(key)) return null;

    // On many keyboards (e.g. German ones), AltGr types characters like `\`
    // or `[`, and browsers report it as Ctrl + Alt.
    final bool altGraph = event.getModifierState('AltGraph');

    return Shortcut(
      key,
      ctrl: event.ctrlKey && !altGraph,
      alt: event.altKey && !altGraph,
      shift: event.shiftKey && !_isPrintable(key),
      meta: event.metaKey,
    );
  }

  static bool _isPrintable(String key) => key.runes.length == 1;

  bool get hasModifier => ctrl || alt || meta;

  /// The modifier that makes shortcuts open pages in a new tab: <kbd>⌘</kbd>
  /// on Macs, and <kbd>Ctrl</kbd> elsewhere, like links.
  bool hasNewTabModifier({required bool isMac}) => isMac ? meta : ctrl;

  Shortcut withNewTabModifier({required bool isMac}) => Shortcut(
    key,
    ctrl: ctrl || !isMac,
    alt: alt,
    shift: shift,
    meta: meta || isMac,
  );

  /// E.g. `Ctrl + Shift + Y`, or `⌘ + .` on Macs.
  String label({required bool isMac}) {
    final bool impliedShift =
        _isPrintable(key) && key != key.toLowerCase(); // e.g. `Y`
    return <String>[
      if (ctrl) isMac ? '⌃' : 'Ctrl',
      if (alt) isMac ? '⌥' : 'Alt',
      if (shift || impliedShift) isMac ? '⇧' : 'Shift',
      if (meta) isMac ? '⌘' : 'Meta',
      _keyLabel,
    ].join(' + ');
  }

  String get _keyLabel => switch (key) {
    ' ' => 'Space',
    'ArrowUp' => '↑',
    'ArrowDown' => '↓',
    'ArrowLeft' => '←',
    'ArrowRight' => '→',
    'Escape' => 'Esc',
    _ when _isPrintable(key) => key.toUpperCase(),
    _ => key,
  };

  Map<String, Object> toJson() => <String, Object>{
    'key': key,
    if (ctrl) 'ctrl': true,
    if (alt) 'alt': true,
    if (shift) 'shift': true,
    if (meta) 'meta': true,
  };

  /// Returns `null` if [json] isn't a valid shortcut.
  static Shortcut? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final Object? key = json['key'];
    if (key is! String || key.isEmpty || _unusableKeys.contains(key)) {
      return null;
    }
    return Shortcut(
      key,
      ctrl: json['ctrl'] == true,
      alt: json['alt'] == true,
      shift: json['shift'] == true,
      meta: json['meta'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Shortcut &&
      key == other.key &&
      ctrl == other.ctrl &&
      alt == other.alt &&
      shift == other.shift &&
      meta == other.meta;

  @override
  int get hashCode => Object.hash(key, ctrl, alt, shift, meta);

  @override
  String toString() => 'Shortcut(${label(isMac: false)})';
}
