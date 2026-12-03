# YouTube Keyboard Navigation Browser Extension

<p align="center">
  <img src="assets/favicon.svg" height="250px" alt="icon">
</p>

<p align="center">
  <a href="https://github.com/FanaroEngineering/youtube_kbd_nav/releases"><img src="https://img.shields.io/github/downloads/FanaroEngineering/youtube_kbd_nav/total.svg" alt="Releases/Downloads" /></a>
  <a href="https://gitter.im/youtube_kbd_nav/community"><img src="https://badges.gitter.im/youtube_kbd_nav/community.svg" alt="Gitter" /></a>
  <a href="https://github.com/FanaroEngineering/youtube_kbd_nav/actions/workflows/dart.yml"><img src="https://github.com/FanaroEngineering/youtube_kbd_nav/actions/workflows/dart.yml/badge.svg?branch=master" alt="Github CI" /></a>
  <a href="https://www.codefactor.io/repository/github/fanaroengineering/youtube_kbd_nav/overview/master"><img src="https://www.codefactor.io/repository/github/fanaroengineering/youtube_kbd_nav/badge/master" alt="Codefactor" /></a>
  <a href="https://www.buymeacoffee.com/psygo"><img src="assets/buy_me_a_coffee_shield.svg" alt="Buy me a coffee! | Sponsor Me!" /></a>
</p>

---

<p align="center">
  <img src="assets/demo.gif" alt="Demo GIF" />
</p>

<p align="center">
  <sub>The GIF above may not reflect the latest set of features. For example, currently, an optional decoration for showing if the video element is the active element exists. Check the <a href="#13-available-shortcuts">table of shortcuts</a> below for more info.</sub>
</p>

---

**Table of Contents**

<div id="user-content-toc">
  <ul>
    <li>
      <a href="#1-for-the-user">1. For the User</a>
      <ul>
        <li><a href="#11-releases">1.1. Releases</a></li>
        <li>
          <a href="#12-how-to-install-it-with-a-zip-file"
            >1.2. How to install it with a zip file</a
          >
          <ul>
            <li>
              <a href="#121-from-the-different-stores"
                >1.2.1. From the Different Stores</a
              >
            </li>
            <li><a href="#122-chrome">1.2.2. Chrome</a></li>
            <li><a href="#123-firefox">1.2.3. Firefox</a></li>
            <li><a href="#124-microsoft-edge">1.2.4. Microsoft Edge</a></li>
          </ul>
        </li>
        <li><a href="#13-available-shortcuts">1.3. Available Shortcuts</a></li>
        <li>
          <a href="#14-autoplay-when-opening-videos"
            >1.4. Autoplay When Opening Videos</a
          >
        </li>
        <li>
          <a href="#15-natively-available-shortcuts-on-youtube"
            >1.5. Natively Available Shortcuts on YouTube</a
          >
          <ul>
            <li><a href="#151-playback">1.5.1. Playback</a></li>
            <li><a href="#152-general">1.5.2. General</a></li>
            <li>
              <a href="#153-subtitle-and-closed-captions"
                >1.5.3. Subtitle and Closed Captions</a
              >
            </li>
            <li><a href="#154-spherical-videos">1.5.4. Spherical Videos</a></li>
          </ul>
        </li>
      </ul>
    </li>
    <li>
      <a href="#2-for-the-developer">2. For the Developer</a>
      <ul>
        <li>
          <a href="#21-future-improvements-development"
            >2.1. Future Improvements (Development)</a
          >
        </li>
        <li>
          <a href="#22-building-with-dart-compile-js"
            >2.2. Building with <code>dart compile js</code></a
          >
        </li>
        <li><a href="#23-testing">2.3. Testing</a></li>
        <li>
          <a href="#24-keeping-up-with-youtube">2.4. Keeping Up with YouTube</a>
        </li>
        <li>
          <a href="#25-visualizing-the-extensions-design-with-uml"
            >2.5. Visualizing the Extension&#39;s Design with UML</a
          >
        </li>
      </ul>
    </li>
  </ul>
</div>

---

## 1. For the User

An extension to make navigating possible with only the keyboard.

> Much of the inspiration for this extension comes from the [`web-search-navigator`][web_search_navigator] extension. Though not that well-known, the [`web-search-navigator`][web_search_navigator] is probably the most useful extension I have. The [`web-search-navigator`][web_search_navigator] extension does offer some of this extension's features, but not all &mdash; and anything beyond Google is experimental there.

Do you have any complaints? Or suggestions for improvements? Then [create an issue for this project][issue_page]. Don't forget that YouTube, like Twitter, Reddit and others, already offers some shortcuts. Just press <kbd>Shift</kbd> + <kbd>?</kbd> on YouTube to check out all of the native shortcuts.

[issue_page]: https://github.com/FanaroEngineering/youtube_kbd_nav/issues
[web_search_navigator]: https://github.com/infokiller/web-search-navigator

### 1.1. Releases

The extension is available on the Chrome, Firefox and Edge extension stores (see below).

You can also directly download this extension's files from the [Releases][release_link] page.

[release_link]: https://github.com/FanaroEngineering/youtube_kbd_nav/releases

### 1.2. How to install it with a zip file

#### 1.2.1. From the Different Stores

Choose one of the links below:

| Browser Extension Store |
| ----------------------- |
| [Chrome][chrome]        |
| [Firefox][firefox]      |
| [Edge][edge]            |

[chrome]: https://chrome.google.com/webstore/detail/youtubekbdnav/lfhpmfgaahemloddkjioinadcoighoih?hl=en&authuser=0
[edge]: https://microsoftedge.microsoft.com/addons/detail/youtube-kbd-nav/kagdmnehbppginlkcdeiimdkglafgcji
[firefox]: https://addons.mozilla.org/en-US/firefox/addon/youtube-kbd-nav/

#### 1.2.2. Chrome

1. Unzip the extension in a local folder.
1. Go to [chrome://extensions/][chrome_extensions]
1. Activate <kbd>Developer mode</kbd> on the upper-right corner.
1. Click on <kbd>Load unpacked</kbd> and choose the folder where you unzipped the extension.

[chrome_extensions]: chrome://extensions/

#### 1.2.3. Firefox

1. Go to [about:debugging][about_debugging]
1. Click on <kbd>This Firefox</kbd>.
1. Click on <kbd>Load Temporary Add-on...</kbd> and load the zip file directly.

[about_debugging]: about:debugging

#### 1.2.4. Microsoft Edge

1. Unzip the extension in a local folder.
1. Go to [edge://extensions][edge_extensions]
1. Activate <kbd>Developer mode</kbd> on the lower-left corner.
1. Click on <kbd>Load unpacked</kbd> and choose the folder where you unzipped the extension.

[edge_extensions]: edge://extensions/

### 1.3. Available Shortcuts

These are the default shortcuts, and you can change any of them, or turn them off, in the extension's options:

- **Chrome** or **Edge**: in the extensions menu (the puzzle piece next to the address bar), click the <kbd>&vellip;</kbd> next to YouTube Kbd Nav, then **Options**.
- **Firefox**: in `about:addons`, click the <kbd>&middot;&middot;&middot;</kbd> next to YouTube Kbd Nav, then **Options**.

Your shortcuts are synced across your devices, and open YouTube tabs pick up the changes right away.

Shortcuts that open a page open it in a new tab when pressed with <kbd>Ctrl</kbd> as well &mdash; or <kbd>&#8984;</kbd> (<kbd>command</kbd>) on Macs &mdash; whatever keys you choose for them.

If, due to a mistake, the table below isn't working as expected, go to the [`lib/src/shortcuts/command.dart`][command_dart] file, which has the default shortcuts, and to the [`lib/src/kbd.dart`][kbd_dart] file, which runs them.

| Default Shortcut                               | Action                                                  |
| ---------------------------------------------- | ------------------------------------------------------- |
| <kbd>Ctrl</kbd> + <kbd>/</kbd>                 | Toggle the whole extension<sup>7</sup>                  |
| <kbd>Shift</kbd> + <kbd>z</kbd>                | Cycle forwards on the thumbnails                        |
| <kbd>Shift</kbd> + <kbd>x</kbd>                | Cycle backwards on the thumbnails                       |
| <kbd>Enter</kbd>                               | Navigate to the selected thumbnail                      |
| <kbd>Ctrl</kbd> + <kbd>Enter</kbd>             | Open a new tab for the selected thumbnail               |
| <kbd>q</kbd>                                   | YouTube Home                                            |
| <kbd>Ctrl</kbd> + <kbd>q</kbd>                 | New Tab to YouTube Home                                 |
| <kbd>h</kbd>                                   | YouTube History                                         |
| <kbd>Ctrl</kbd> + <kbd>h</kbd>                 | New Tab to YouTube History                              |
| <kbd>u</kbd>                                   | Toggle subscription to the channel<sup>1 \| 9</sup>     |
| <kbd>Shift</kbd> + <kbd>v</kbd>                | Like the video<sup>1</sup>                              |
| <kbd>n</kbd>                                   | Dislike the video<sup>1 \| 12</sup>                     |
| <kbd>b</kbd>                                   | Copies the shortened URL of the video<sup>2</sup>       |
| <kbd>y</kbd>                                   | Opens the notification pop-up                           |
| <kbd>Ctrl</kbd> + <kbd>y</kbd>                 | Add video to the watch later<sup>6</sup> playlist       |
| <kbd>Ctrl</kbd> + <kbd>[</kbd>                 | Focuses on the comment box<sup>2 \| 3</sup>             |
| <kbd>Ctrl</kbd> + <kbd>]</kbd>                 | Toggles the expansion of the description<sup>2</sup>    |
| <kbd>;</kbd>                                   | Go to the channel's page<sup>4</sup>                    |
| <kbd>Ctrl</kbd> + <kbd>;</kbd>                 | Go to the channel's page on a new tab<sup>4</sup>       |
| <kbd>+</kbd> (<kbd>Shift</kbd> + <kbd>=</kbd>) | Go to the video's channel<sup>2</sup>                   |
| <kbd>Ctrl</kbd> + <kbd>+</kbd>                 | Go to the video's channel on a new tab<sup>2</sup>      |
| <kbd>\\</kbd>                                  | Release or restore the player's focus<sup>5</sup>       |
| <kbd>Shift</kbd> + <kbd>w</kbd>                | Toggle Picture-in-Picture (PIP) mode<sup>10</sup>       |
| <kbd>Space</kbd>                               | Play or pause the Short<sup>11</sup>                    |
| <kbd>.</kbd>                                   | Go to the Watch Later playlist<sup>8</sup>              |
| <kbd>Ctrl</kbd> + <kbd>.</kbd>                 | Go to the Watch Later playlist in a new tab<sup>8</sup> |

<sub>1: Only works when signed in, on a video page or a Short.</sub> \
<sub>2: Only works on a video page or a Short.</sub> \
<sub>3: On video pages, the comment section needs to be loaded for this to work. On Shorts, it opens the comments first.</sub> \
<sub>4: Since YouTube doesn't expose the channel's link when you're on a video page, this shortcut won't work on video pages.</sub> \
<sub>5: On video pages and Shorts, the player keeps the focus, so that YouTube's player shortcuts (e.g. <kbd>Space</kbd> or the arrows) always act on the video: whatever you click still works, but the focus then goes back to the player. Only <kbd>\\</kbd> takes the focus away from the player, until you press it again (or open another video). That includes the player's own controls (e.g. after clicking the progress bar, the arrows still change the volume) and, on Shorts, the buttons around it (e.g. after clicking like, <kbd>Space</kbd> pauses the Short instead of pressing like again). Text fields (e.g. the search or comment boxes), open menus and dialogs (including the player's settings), and the live chat keep the focus while you use them. To see whether the player has the focus, turn on **Show whether the player has the focus** in the extension's options: a line at the bottom of the player (a thicker one at its top on Shorts) is then red while the player has it, and dark blue once it's released. It's hidden by default.</sub> \
<sub>6: Adds the selected thumbnail or, if no thumbnail is selected and you're on a video page or a Short, the video itself.</sub> \
<sub>7: The extension logo appears right next to YouTube's when the extension is enabled.</sub> \
<sub>8: Once in the Watch Later playlist page, press <kbd>.</kbd> again to play the videos.</sub> \
<sub>9: To unsubscribe, press it once to open YouTube's "Unsubscribe from ...?" dialog, and then again to confirm it.</sub> \
<sub>10: Not available on Firefox, which doesn't implement the Picture-in-Picture API &mdash; use Firefox's own Picture-in-Picture button instead.</sub> \
<sub>11: Only on Shorts, where YouTube's own <kbd>Space</kbd> doesn't play or pause the video (only its <kbd>k</kbd> does). On regular videos, <kbd>Space</kbd> is YouTube's.</sub> \
<sub>12: YouTube doesn't always show a dislike button on Shorts.</sub>

Some of these shortcuts (subscribing, adding to Watch Later and, on Shorts, the comments and the description) rely on YouTube's labels being in English, since nothing else tells those menu items apart.

[command_dart]: lib/src/shortcuts/command.dart
[kbd_dart]: lib/src/kbd.dart

### 1.4. Autoplay When Opening Videos

YouTube starts playing a video or a Short as soon as you open it. To have the videos and Shorts you open wait for you instead, turn autoplay off with the button that the extension adds to the player (a play icon, crossed out while autoplay is off), or with **Autoplay videos when opening them** in the extension's options. On video pages, the button is to the left of YouTube's own Autoplay switch; on Shorts, it's first among the buttons at the top right.

- Like the shortcuts, it's synced across your devices, and open YouTube tabs pick up the change right away.
- A video or Short that starts by itself once opened (or its ad) gets paused right away. Press <kbd>k</kbd>, or click play, to start it (on Shorts, <kbd>Space</kbd> or a click on the Short work too).
- YouTube only shows a Short's controls, the button included, once the Short has started.
- YouTube's own Autoplay, which plays the next video once one ends, keeps working. Turn it off with YouTube's switch.
- Turning the whole extension off (<kbd>Ctrl</kbd> + <kbd>/</kbd> by default) leaves YouTube's autoplay as it is, and removes the button.

### 1.5. Natively Available Shortcuts on YouTube

#### 1.5.1. Playback

| Shortcut                                                         | Action                                         |
| ---------------------------------------------------------------- | ---------------------------------------------- |
| Toggle play/pause                                                | <kbd>k</kbd>                                   |
| Rewind 10 seconds                                                | <kbd>j</kbd>                                   |
| Fast forward 10 seconds                                          | <kbd>l</kbd>                                   |
| Previous Video                                                   | <kbd>P</kbd> (<kbd>Shift</kbd> + <kbd>p</kbd>) |
| Next Video                                                       | <kbd>N</kbd> (<kbd>Shift</kbd> + <kbd>n</kbd>) |
| Previous Frame (while paused)                                    | <kbd>,</kbd>                                   |
| Next frame (while paused)                                        | <kbd>.</kbd>                                   |
| Decrease playback rate                                           | <kbd><</kbd> (<kbd>Shift</kbd> + <kbd>,</kbd>) |
| Increase playback rate                                           | <kbd>></kbd> (<kbd>Shift</kbd> + <kbd>.</kbd>) |
| Seek to specific point in the video (7 advances to 70% duration) | <kbd>0</kbd>...<kbd>9</kbd>                    |

#### 1.5.2. General

| Shortcut                           | Action         |
| ---------------------------------- | -------------- |
| Toggle full screen                 | <kbd>f</kbd>   |
| Toggle theater mode                | <kbd>t</kbd>   |
| Toggle miniplayer                  | <kbd>i</kbd>   |
| Close miniplayer or current dialog | <kbd>Esc</kbd> |
| Toggle mute                        | <kbd>m</kbd>   |

#### 1.5.3. Subtitle and Closed Captions

| Shortcut                                               | Action       |
| ------------------------------------------------------ | ------------ |
| If the video supports captions, toggle captions ON/OFF | <kbd>c</kbd> |
| Rotate through different text opacity levels           | <kbd>o</kbd> |
| Rotate through different window opacity levels         | <kbd>w</kbd> |
| Rotate through font sizes (increasing)                 | <kbd>+</kbd> |
| Rotate thorugh font sizes (decreasing)                 | <kbd>-</kbd> |

#### 1.5.4. Spherical Videos

| Shortcut  | Action                                 |
| --------- | -------------------------------------- |
| Pan up    | <kbd>w</kbd>                           |
| Pan left  | <kbd>a</kbd>                           |
| Pan down  | <kbd>s</kbd>                           |
| Pan right | <kbd>d</kbd>                           |
| Zoom in   | <kbd>+</kbd> on numpad or <kbd>]</kbd> |
| Zoom out  | <kbd>-</kbd> on numpad or <kbd>]</kbd> |

## 2. For the Developer

### 2.1. Future Improvements (Development)

- [ ] Add driver tests to the `Kbd` class.
  - The [webdriver package][webdriver] will probably be necessary.

[webdriver]: https://pub.dev/packages/webdriver

### 2.2. Building with `dart compile js`

Originally, I was using the [webdev][webdev_docs] with the discontinued [webext][webext_github], but they both add way too much stuff to something that should be way simpler.

> If you have uploaded a local zip of a build to Firefox, rebuilding will probably give back an error because Firefox will deny overwrites or deletions of the previous build.

Basically, [a JS browser extension consists of very few specific JS files][mdn_ext_docs], so, when using Dart, the only things you will end up needing to do are:

1. Use `dart compile js` to convert Dart to JS.
   - For example:

     ```sh
     dart compile js --csp -O4 --no-source-maps -o build/content.dart.js web/content.dart
     ```

     - The `-O{0|1|2|3|4}` argument refers to the optimizations the compiler is allowed to do. The higher the more aggressive &mdash; which might cause problems. Refer to the [`dart compile js` docs][dart2js_docs] for more info.
     - The `--csp` option: _disables dynamic generation of code in the generated output. This is necessary to satisfy CSP restrictions_. Check out the [`dart compile js` docs][dart2js_docs] for more info.

1. Copy `web/manifest.json` (a [Manifest V3][manifest_v3] one &mdash; Chrome and Edge no longer support Manifest V2), `web/options.html` and the icons in `assets` (`favicon.svg` and its PNGs) next to it.
   - The PNGs are the extension's icons in the browser and in the stores, since Chrome doesn't take SVG icons. If you change `favicon.svg`, render them again with `tool/icons.sh`.
1. Pack it into a zip file, with `manifest.json` at its root.
   - For example, in Powershell:

     ```ps1
     $version = (Get-Content -Raw "web/manifest.json" | ConvertFrom-Json).version
     $compress = @{
         Path = "build/*"
         CompressionLevel = "Fastest"
         DestinationPath = "build/build_$version.zip"
     }
     Compress-Archive @compress
     ```

The scripts that do all of that are in the [`tool`][tool_folder] folder &mdash; `tool/build.sh` or `tool/build.ps1` &mdash; and output both the `build` folder (which you can load unpacked into the browser) and a zip named after the extension's version in `web/manifest.json`, e.g. `build/build_1.3.2.zip`.

[dart2js_docs]: https://dart.dev/tools/dart-compile#js
[manifest_v3]: https://developer.chrome.com/docs/extensions/develop/migrate/what-is-mv3
[mdn_ext_docs]: https://developer.mozilla.org/en-US/docs/Mozilla/Add-ons/WebExtensions
[tool_folder]: https://github.com/FanaroEngineering/youtube_kbd_nav/tree/master/tool
[webdev_docs]: https://dart.dev/tools/webdev
[webext_github]: https://github.com/dart-browser/webext

### 2.3. Testing

The tests run on Chrome (see `dart_test.yaml`), which needs to be installed:

```sh
dart test
```

Most tests mount a small copy of YouTube's DOM on the test page and check that the extension finds and clicks the right elements.

### 2.4. Keeping Up with YouTube

YouTube changes its HTML every now and then, which is what usually breaks this extension. When a shortcut stops working, inspect the page (DevTools) and update the corresponding selector &mdash; they're all in [`lib/src/components`][components_folder] &mdash; along with the copy of YouTube's DOM in the corresponding test. A few things to keep in mind:

- YouTube is a single-page app: pages you visited earlier stay in the DOM, hidden, so queries should be scoped to the page on screen (`activePage`).
- Most thumbnails are `yt-lockup-view-model`s nowadays, and YouTube's class names are generated (e.g. `ytLockupViewModelContentImage`), so prefer tag names, ids and `href`s over classes.
- Menus and dialogs are only rendered (in `ytd-popup-container`) after the button that opens them is clicked.

[components_folder]: lib/src/components

### 2.5. Visualizing the Extension's Design with UML

The UML diagram in the `docs` folder has been generated with the the help of the &mdash; great &mdash; [`dcdg`][dcdg_on_pub] Dart package. The standard output is based on the PlantUML standard and, if you use VS Code, you can visualize it by installing [GraphViz][graphviz_download] and the [PlantUML VS Code Extension][plantuml_vscode].

Activate `dcdg` with:

```sh
dart pub global activate dcdg # only necessary once
```

Then generate the UML diagram with:

```sh
dart pub global run dcdg -o docs/uml.puml
```

[dcdg_on_pub]: https://pub.dev/packages/dcdg/install
[graphviz_download]: https://graphviz.gitlab.io/download/
[plantuml_vscode]: https://marketplace.visualstudio.com/items?itemName=jebbs.plantuml
