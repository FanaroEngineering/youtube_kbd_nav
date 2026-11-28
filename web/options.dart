import 'package:web/web.dart' show document, window;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart'
    show ChromeShortcutStorage, OptionsPage;

void main() => OptionsPage(
  document.querySelector('#options')!,
  storage: ChromeShortcutStorage.available(),
  isMac: window.navigator.userAgent.contains('Mac'),
).start();
