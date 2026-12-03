import 'dart:async' show Future, unawaited;
import 'dart:js_interop' show BoolToJSBoolean, FunctionToJSExportedDartFunction;

import 'package:web/web.dart'
    show
        Document,
        Element,
        Event,
        HTMLElement,
        HTMLInputElement,
        KeyboardEvent,
        document;

import '../settings/setting_storage.dart'
    show
        AutoplayStorage,
        PlayerDecorationStorage,
        SettingStorage,
        ShortcutStorage;
import '../shortcuts/command.dart' show Command, CommandGroup;
import '../shortcuts/keymap.dart'
    show Keymap, NewTabModifierReserved, ShortcutProblem, ShortcutTaken;
import '../shortcuts/shortcut.dart' show Shortcut;
import '../utils/annotations.dart' show VisibleForTesting;

enum _Status { info, success, error }

/// A setting that's either on or off, shown as a checkbox.
class _Toggle {
  /// The checkbox's.
  final String id;

  final String label, hint;

  /// What the page says once it's turned on or off.
  final String onMessage, offMessage;

  final SettingStorage<bool>? storage;

  /// Its default, until it's loaded.
  bool isOn;

  _Toggle({
    required this.id,
    required this.label,
    required this.hint,
    required this.onMessage,
    required this.offMessage,
    required this.storage,
    required this.isOn,
  });
}

/// The extension's options page, where the shortcuts, and the other settings
/// (e.g. whether videos autoplay when opened), can be changed.
///
/// Changes are saved right away, and YouTube's tabs pick them up without
/// being reloaded.
class OptionsPage {
  final Element _root;
  final ShortcutStorage? _storage;
  final _Toggle _autoplay, _playerDecoration;
  final bool _isMac;
  final Document _document;

  Keymap _keymap = Keymap.defaults();

  /// The command whose new shortcut is being pressed, if any.
  Command? _recording;

  /// Rendering removes the focused button, which blurs it, and blurring the
  /// button that's recording would cancel the recording (and render again).
  bool _rendering = false;

  /// The storages are `null` when the browser doesn't provide one, in which
  /// case the defaults are shown and nothing can be changed.
  OptionsPage(
    this._root, {
    required ShortcutStorage? storage,
    AutoplayStorage? autoplayStorage,
    PlayerDecorationStorage? playerDecorationStorage,
    required bool isMac,
    @VisibleForTesting.document() Document? doc,
  }) : _storage = storage,
       _autoplay = _Toggle(
         id: 'autoplay',
         label: 'Autoplay videos when opening them',
         hint:
             'With it off, the videos and Shorts you open (and their ads) '
             'wait for you to start them. It can also be turned off with its '
             "button in the player. YouTube's own Autoplay, which plays the "
             "next video once one ends, isn't affected.",
         onMessage: 'Videos autoplay again when you open them.',
         offMessage: 'Videos no longer autoplay when you open them.',
         storage: autoplayStorage,
         isOn: true,
       ),
       _playerDecoration = _Toggle(
         id: 'player-decoration',
         label: 'Show whether the player has the focus',
         hint:
             'With a line along the player, at its bottom on videos and at '
             'the top of Shorts: red while the player has the focus, which '
             "makes YouTube's player shortcuts (e.g. the arrows) act on the "
             "video, and dark blue once it's released.",
         onMessage: 'The player now shows whether it has the focus.',
         offMessage: 'The player no longer shows whether it has the focus.',
         storage: playerDecorationStorage,
         isOn: false,
       ),
       _isMac = isMac,
       _document = doc ?? document;

  Future<void> start() async {
    _document.addEventListener(
      'keydown',
      ((KeyboardEvent event) => _onKeyDown(event)).toJS,
      // Before anything else can react to the keys being recorded.
      true.toJS,
    );

    await _load(_autoplay);
    await _load(_playerDecoration);
    final ShortcutStorage? storage = _storage;
    if (storage == null) {
      _render();
      _setStatus(
        "Your browser doesn't let the extension store settings, so they "
        "can't be changed.",
        kind: _Status.error,
      );
      return;
    }

    try {
      _keymap = await storage.load();
      _render();
    } on Object catch (error) {
      _render();
      _setStatus("Couldn't load your shortcuts: $error", kind: _Status.error);
    }
    storage.onChange((Keymap keymap) {
      // The storage also reports the page's own changes.
      if (keymap == _keymap) return;
      _keymap = keymap;
      if (_recording == null) _render();
    });
  }

  Future<void> _load(_Toggle toggle) async {
    final SettingStorage<bool>? storage = toggle.storage;
    if (storage == null) return;

    try {
      toggle.isOn = await storage.load();
    } on Object catch (_) {
      // Shows its default, which the extension then keeps too.
    }
    storage.onChange((bool isOn) {
      if (isOn == toggle.isOn) return;
      toggle.isOn = isOn;
      if (_recording == null) _render();
    });
  }

  String get _newTabModifier => _isMac ? '⌘' : 'Ctrl';

  // --------------------------------------------------------------------------
  // Turning settings on and off

  Future<void> _turn(_Toggle toggle, {required bool on}) async {
    toggle.isOn = on;
    try {
      await toggle.storage!.save(on);
      _setStatus(
        on ? toggle.onMessage : toggle.offMessage,
        kind: _Status.success,
      );
    } on Object catch (error) {
      toggle.isOn = !on;
      _render();
      _setStatus("Couldn't save your settings: $error", kind: _Status.error);
    }
  }

  // --------------------------------------------------------------------------
  // Changing the shortcuts

  Future<void> _change(Keymap keymap, Command command, String message) async {
    _keymap = keymap;
    _recording = null;
    _render(focusOn: command);

    try {
      await _storage!.save(keymap);
      _setStatus(message, kind: _Status.success);
    } on Object catch (error) {
      _setStatus("Couldn't save your shortcuts: $error", kind: _Status.error);
    }
  }

  void _startRecording(Command command) {
    _recording = command;
    _render(focusOn: command);
    _setStatus('Press the new keys for “${command.label}”, or Esc to cancel.');
  }

  void _cancelRecording() {
    final Command? command = _recording;
    if (command == null || _rendering) return;
    _recording = null;
    _render(focusOn: command);
    _setStatus('');
  }

  void _onKeyDown(KeyboardEvent event) {
    final Command? command = _recording;
    if (command == null) return;

    if (event.key == 'Tab') {
      // Lets the focus move on, as usual.
      _cancelRecording();
      return;
    }
    event
      ..preventDefault()
      ..stopPropagation();
    if (event.key == 'Escape') {
      _cancelRecording();
      return;
    }

    final Shortcut? shortcut = Shortcut.fromEvent(event);
    // Still pressing the modifiers.
    if (shortcut == null) return;

    final ShortcutProblem? problem = _keymap.problemWith(
      command,
      shortcut,
      isMac: _isMac,
    );
    if (problem != null) {
      _setStatus(_describe(problem, shortcut), kind: _Status.error);
      return;
    }

    _change(
      _keymap.withShortcut(command, shortcut),
      command,
      '“${command.label}” is now ${shortcut.label(isMac: _isMac)}.',
    );
  }

  String _describe(ShortcutProblem problem, Shortcut shortcut) {
    final String keys = shortcut.label(isMac: _isMac);
    return switch (problem) {
      ShortcutTaken(:final Command command, :final bool inNewTab) =>
        '$keys is already used to “${command.label}”'
            '${inNewTab ? ' (in a new tab)' : ''}. Change that one first, '
            'or press other keys.',
      NewTabModifierReserved() =>
        '$_newTabModifier is what opens the page in a new tab, so this '
            "shortcut can't use it. Press other keys.",
    };
  }

  // --------------------------------------------------------------------------
  // Rendering

  /// Keeps the focus on [focusOn]'s shortcut button, or else on whatever had
  /// it, which matters when using the page with the keyboard.
  void _render({Command? focusOn}) {
    final String? toFocus = focusOn != null
        ? '[data-command="${focusOn.id}"] .shortcut'
        : _selectorOfFocused();

    _rendering = true;
    try {
      _renderContents();
    } finally {
      _rendering = false;
    }

    if (toFocus != null) {
      (_root.querySelector(toFocus) as HTMLElement?)?.focus();
    }
  }

  /// A selector that finds the focused button again after rendering, e.g.
  /// `[data-command="like"] .reset`.
  String? _selectorOfFocused() {
    final Element? focused = _document.activeElement;
    if (focused == null || !_root.contains(focused)) return null;

    final String button = focused.id.isNotEmpty
        ? '#${focused.id}'
        : '.${focused.classList.item(0)}';
    final String? command = focused
        .closest('[data-command]')
        ?.getAttribute('data-command');
    return command == null ? button : '[data-command="$command"] $button';
  }

  void _renderContents() {
    while (_root.firstChild != null) {
      _root.removeChild(_root.firstChild!);
    }

    _root
      ..appendChild(_element('h1', text: 'YouTube Kbd Nav Options'))
      ..appendChild(_settings('Playback', _autoplay))
      ..appendChild(_settings('Appearance', _playerDecoration))
      ..appendChild(
        _element(
          'p',
          className: 'hint shortcuts-hint',
          text:
              'Click on a shortcut, then press its new keys. Shortcuts that '
              'open a page open it in a new tab when pressed with '
              '$_newTabModifier.',
        ),
      );
    for (final CommandGroup group in CommandGroup.values) {
      _root.appendChild(_group(group));
    }
    _root
      ..appendChild(
        _element(
          'div',
          className: 'footer',
          children: <Element>[
            _button(
              'Reset all to the defaults',
              id: 'reset-all',
              disabled: _keymap.isAllDefault || _storage == null,
              onClick: () => _change(
                Keymap.defaults(),
                Command.values.first,
                'All shortcuts are back to their defaults.',
              ),
            ),
          ],
        ),
      )
      ..appendChild(
        _element(
          'p',
          id: 'status',
          attributes: <String, String>{'role': 'status', 'aria-live': 'polite'},
        ),
      );
  }

  /// A section titled [title], with [toggle]'s checkbox.
  Element _settings(String title, _Toggle toggle) {
    final String hintId = '${toggle.id}-hint';
    final Element checkbox = _element(
      'input',
      id: toggle.id,
      attributes: <String, String>{
        'type': 'checkbox',
        'aria-describedby': hintId,
        if (toggle.isOn) 'checked': '',
        if (toggle.storage == null) 'disabled': '',
      },
    );
    checkbox.addEventListener(
      'change',
      ((Event _) {
        unawaited(_turn(toggle, on: (checkbox as HTMLInputElement).checked));
      }).toJS,
    );

    return _element(
      'section',
      children: <Element>[
        _element('h2', text: title),
        _element(
          'label',
          className: 'setting',
          children: <Element>[
            checkbox,
            _element('span', text: toggle.label),
          ],
        ),
        _element(
          'p',
          id: hintId,
          className: 'hint setting-hint',
          text: toggle.hint,
        ),
      ],
    );
  }

  Element _group(CommandGroup group) => _element(
    'section',
    children: <Element>[
      _element('h2', text: group.label),
      _element(
        'table',
        children: <Element>[
          _element(
            'tbody',
            children: <Element>[
              for (final Command command in Command.values)
                if (command.group == group) _row(command),
            ],
          ),
        ],
      ),
    ],
  );

  Element _row(Command command) {
    final Shortcut? shortcut = _keymap[command];
    final bool isRecording = _recording == command;
    final bool canChange = _storage != null;
    final String current = shortcut?.label(isMac: _isMac) ?? 'Off';

    return _element(
      'tr',
      attributes: <String, String>{'data-command': command.id},
      children: <Element>[
        _element(
          'th',
          text: command.label,
          attributes: <String, String>{'scope': 'row'},
        ),
        _element(
          'td',
          className: 'keys',
          children: <Element>[
            _button(
              isRecording ? 'Press the new keys…' : current,
              className:
                  'shortcut${isRecording ? ' recording' : ''}'
                  '${shortcut == null ? ' off' : ''}',
              label: isRecording
                  ? 'Press the new keys for ${command.label}, or Esc to cancel'
                  : 'Change the shortcut to ${command.label}, currently '
                        '$current',
              disabled: !canChange,
              onClick: () =>
                  isRecording ? _cancelRecording() : _startRecording(command),
              onBlur: isRecording ? _cancelRecording : null,
            ),
          ],
        ),
        _element(
          'td',
          className: 'actions',
          children: <Element>[
            if (canChange && !_keymap.isDefault(command))
              _button(
                'Reset',
                className: 'reset',
                label:
                    'Reset ${command.label} to '
                    '${command.defaultShortcut.label(isMac: _isMac)}',
                onClick: () => _change(
                  _keymap.reset(command),
                  command,
                  '“${command.label}” is back to '
                  '${command.defaultShortcut.label(isMac: _isMac)}.',
                ),
              ),
            if (canChange && shortcut != null)
              _button(
                'Turn off',
                className: 'turn-off',
                label: 'Turn off ${command.label}',
                onClick: () => _change(
                  _keymap.withShortcut(command, null),
                  command,
                  '“${command.label}” is now off.',
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _setStatus(String message, {_Status kind = _Status.info}) {
    final Element? status = _root.querySelector('#status');
    if (status == null) return;
    status
      ..textContent = message
      ..className = kind.name;
  }

  Element _button(
    String text, {
    required void Function() onClick,
    String? id,
    String? className,
    String? label,
    bool disabled = false,
    void Function()? onBlur,
  }) {
    final Element button = _element(
      'button',
      text: text,
      id: id,
      className: className,
      attributes: <String, String>{
        'type': 'button',
        'aria-label': ?label,
        if (disabled) 'disabled': '',
      },
    );
    button.addEventListener('click', ((Event _) => onClick()).toJS);
    if (onBlur != null) {
      button.addEventListener('blur', ((Event _) => onBlur()).toJS);
    }
    return button;
  }

  Element _element(
    String tag, {
    String? text,
    String? id,
    String? className,
    Map<String, String> attributes = const <String, String>{},
    List<Element> children = const <Element>[],
  }) {
    final Element element = _document.createElement(tag);
    if (text != null) element.textContent = text;
    if (id != null) element.id = id;
    if (className != null) element.className = className;
    attributes.forEach(
      (String name, String value) => element.setAttribute(name, value),
    );
    for (final Element child in children) {
      element.appendChild(child);
    }
    return element;
  }
}
