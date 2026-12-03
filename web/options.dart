import 'package:web/web.dart' show document, window;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart'
    show ChromeSettingStorage, OptionsPage;

void main() => OptionsPage(
  document.querySelector('#options')!,
  storage: ChromeSettingStorage.shortcuts(),
  autoplayStorage: ChromeSettingStorage.autoplay(),
  playerDecorationStorage: ChromeSettingStorage.playerDecoration(),
  isMac: window.navigator.userAgent.contains('Mac'),
).start();
