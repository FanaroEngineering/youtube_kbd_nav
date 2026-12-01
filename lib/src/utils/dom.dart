import 'dart:async' show Future;

import 'package:web/web.dart' show Document, Element, HTMLElement, NodeList;

/// Small helpers on top of `package:web`, which only exposes the raw DOM API.
extension ElementQueries on Element {
  /// All descendants matching [selectors], as a Dart [List].
  List<Element> queryAll(String selectors) =>
      querySelectorAll(selectors).toElements();

  /// The first descendant matching one of [selectorsByPriority], trying each
  /// selector in order (unlike a comma-separated selector, which returns the
  /// first match in document order).
  Element? queryFirstOf(List<String> selectorsByPriority) {
    for (final String selectors in selectorsByPriority) {
      final Element? match = querySelector(selectors);
      if (match != null) return match;
    }
    return null;
  }

  /// Whether the browser actually renders the element, i.e. it isn't
  /// `display: none` itself or inside something that is.
  bool get isRendered => getClientRects().length > 0;

  /// Whether the user can type into the element, e.g. the search box or a
  /// comment box.
  ///
  /// Inputs that can't be typed into (e.g. sliders, like the volume of
  /// Shorts, or checkboxes) don't count.
  bool get isTextField {
    const List<String> fieldTags = <String>['TEXTAREA', 'SELECT'];
    const List<String> untypedInputTypes = <String>[
      'button',
      'checkbox',
      'color',
      'file',
      'hidden',
      'image',
      'radio',
      'range',
      'reset',
      'submit',
    ];
    final String tag = tagName.toUpperCase();
    if (tag == 'INPUT') {
      final String type = (getAttribute('type') ?? 'text').toLowerCase();
      return !untypedInputTypes.contains(type);
    }
    return fieldTags.contains(tag) ||
        closest('[contenteditable]:not([contenteditable="false"])') != null;
  }

  /// The element's text with collapsed whitespace, in lower case.
  String get normalizedText =>
      (textContent ?? '').trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  /// Clicks the element. Only HTML elements have `click()`, which is all this
  /// extension ever clicks: buttons, anchors and YouTube's custom elements.
  void click() => (this as HTMLElement).click();
}

extension NodeListToElements on NodeList {
  List<Element> toElements() => <Element>[
    for (int i = 0; i < length; i++) item(i)! as Element,
  ];
}

extension DocumentQueries on Document {
  List<Element> queryAll(String selectors) =>
      querySelectorAll(selectors).toElements();

  /// See [ElementQueries.queryFirstOf].
  Element? queryFirstOf(List<String> selectorsByPriority) =>
      documentElement?.queryFirstOf(selectorsByPriority);

  /// YouTube is a single-page app: `ytd-page-manager` keeps the pages you
  /// visited earlier in the DOM, only hiding them. Querying the whole document
  /// would therefore also find elements of those hidden pages.
  ///
  /// Falls back to the whole document outside of YouTube (e.g. in tests).
  Element get activePage =>
      querySelector('ytd-page-manager > :not([hidden])') ?? documentElement!;
}

/// Polls [find] until it returns something or [timeout] expires.
///
/// YouTube renders menus and dialogs lazily, only after the button that
/// opens them is clicked, so we need to wait for them to show up.
Future<T?> waitFor<T extends Object>(
  T? Function() find, {
  Duration timeout = const Duration(seconds: 3),
  Duration interval = const Duration(milliseconds: 50),
}) async {
  final Stopwatch stopwatch = Stopwatch()..start();
  while (stopwatch.elapsed < timeout) {
    final T? found = find();
    if (found != null) return found;
    await Future<void>.delayed(interval);
  }
  return find();
}
