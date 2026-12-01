import 'package:test/test.dart' show expect, test;
import 'package:youtube_kbd_nav/src/utils/dom.dart';

import 'utils.dart';

void main() {
  test('Text fields are what can be typed into', () {
    mount('''
      <input id="text">
      <input id="search" type="search">
      <input id="number" type="number">
      <textarea id="textarea"></textarea>
      <select id="select"></select>
      <div contenteditable="true"><span id="in-editable">A comment</span></div>

      <!-- e.g. the volume of Shorts -->
      <input id="range" type="range">
      <input id="checkbox" type="checkbox">
      <input id="submit" type="submit">
      <div id="not-editable" contenteditable="false"></div>
      <button id="button">Like</button>
    ''');

    for (final String id in <String>[
      'text',
      'search',
      'number',
      'textarea',
      'select',
      'in-editable',
    ]) {
      expect(find('#$id').isTextField, true, reason: id);
    }
    for (final String id in <String>[
      'range',
      'checkbox',
      'submit',
      'not-editable',
      'button',
    ]) {
      expect(find('#$id').isTextField, false, reason: id);
    }
  });
}
