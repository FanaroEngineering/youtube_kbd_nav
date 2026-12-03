## Unreleased

- The line along the player that shows whether it has the focus is now hidden by default. To show it, turn on **Show whether the player has the focus** in the extension's options.

## 1.5.2

- The line along the player that shows whether it has the focus can now be hidden, on video pages and Shorts, by turning off **Show whether the player has the focus** in the extension's options.
    - Like the other settings, it's synced across your devices, and open YouTube tabs pick up the change right away.

## 1.5.1

- The line along the player that shows it has the focus is now in YouTube's red, instead of orange, on video pages and Shorts.
- The buttons on the right of Shorts (e.g. like) are now 4px further away from the Short.

## 1.5.0

- Videos and Shorts can now be kept from playing by themselves when you open them, with a new button in the player (a play icon, crossed out while autoplay is off), or in the options.
    - On video pages, the button is to the left of YouTube's own Autoplay switch. On Shorts, it's first among the Short's buttons at the top right, looking like the buttons next to it, though YouTube only shows a Short's controls once it has started.
    - A video or Short that starts by itself once opened (or scrolled to), or its ad, gets paused right away, and plays once you start it (e.g. with <kbd>k</kbd>, or, on Shorts, <kbd>Space</kbd> or a click on the Short).
    - YouTube's own Autoplay, which plays the next video once one ends, still works.
    - Like the shortcuts, it's synced across your devices, and open YouTube tabs pick up the change right away.
    - The extension now starts with the page, so that a video that starts while the page loads is paused before it's heard.
- Some shortcuts now use <kbd>Shift</kbd>:
    - Cycling through the thumbnails is now <kbd>Shift</kbd> + <kbd>z</kbd> and <kbd>Shift</kbd> + <kbd>x</kbd>, instead of <kbd>z</kbd> and <kbd>x</kbd>, which other extensions use too.
    - Liking the video is now <kbd>Shift</kbd> + <kbd>v</kbd>, instead of <kbd>v</kbd>.
    - Going to the video's channel is now <kbd>+</kbd> (<kbd>Shift</kbd> + <kbd>=</kbd> on most keyboards), instead of <kbd>=</kbd>.
    - Picture-in-Picture is now <kbd>Shift</kbd> + <kbd>w</kbd>, instead of <kbd>w</kbd>.
    - If you had given one of your own shortcuts to one of these, it keeps it, and the default shortcut that would take it is turned off instead (you can give that one another shortcut in the options).
- The options page is now "YouTube Kbd Nav Options", with the new setting above the shortcuts.

## 1.4.0

- On Shorts, the player now keeps the focus too, like on video pages: clicking the Short's controls (e.g. its progress bar or volume) or its buttons (e.g. like) gives the focus back to the player, so that, e.g., <kbd>Space</kbd> pauses the Short instead of pressing like again. <kbd>\\</kbd> releases and restores it there too.
    - Its decoration is a thicker line at the top of the Short, since its channel and progress bar are at the bottom.
    - The focus also comes back after moving to the next Short, while YouTube hides the player for a moment.
- <kbd>Space</kbd> no longer also scrolls down to the next Short, e.g. with the focus on the Short's progress bar.
- The Shorts shortcuts (e.g. like, subscribe or the description) work again on YouTube's new layout of Shorts, with their controls at the top.
- Sliders (e.g. the volume of Shorts) and checkboxes no longer count as text fields, which turned the shortcuts off while they had the focus.

## 1.3.2

- Clicking the player's own controls (e.g. its progress bar or its buttons) now gives the focus back to the player too, so that, e.g., the up and down arrows keep changing the volume instead of moving the progress bar. The player's settings menu still keeps the focus while it's open, and so do its controls when reached with the keyboard (e.g. <kbd>Tab</kbd>).
- The decoration at the bottom of the player no longer blinks when the focus goes back to the player.

## 1.3.1

- The extension's code now calls `chrome.storage.sync` by its full name, so that the Chrome Web Store's review can tell that the `storage` permission is used (it keeps your custom shortcuts). Nothing else changes.

## 1.3.0

- <kbd>Space</kbd> now plays or pauses Shorts, which YouTube's own <kbd>Space</kbd> doesn't (only its <kbd>k</kbd> does). Like the other shortcuts, it can be changed or turned off in the options.
- The video shortcuts now work on Shorts too: like, subscribe, the comment box (which opens the comments first), the description, adding to Watch Later, copying the link (`https://youtube.com/shorts/<id>`), going to the channel, and Picture-in-Picture.
    - YouTube doesn't currently have a dislike button on Shorts, though.
    - The options page's "Video page" section is now "Videos and Shorts".

## 1.2.0

- The shortcuts can now be customized, or turned off, in the extension's options page.
    - They're synced across your devices, and open YouTube tabs pick up the changes right away.
    - Shortcuts that open a page still open it in a new tab when pressed with <kbd>Ctrl</kbd> (<kbd>&#8984;</kbd> on Macs).
    - This needs the `storage` permission, which browsers don't warn about.
- Shortcuts now only work with their exact modifiers: e.g. <kbd>&#8984;</kbd> + <kbd>v</kbd> (pasting) no longer likes the video, and <kbd>Ctrl</kbd> + <kbd>z</kbd> no longer selects a thumbnail.
- Subscribing is now <kbd>u</kbd> by default, instead of <kbd>e</kbd>, which other extensions use too (e.g. Video Speed Controller). <kbd>e</kbd> can be set back in the options.
- New logo, for the extension's icon and next to YouTube's logo.
    - The toolbar's icon now fills its button, instead of looking tiny next to the other extensions'.
    - Next to YouTube's logo, it no longer overlaps YouTube's country code (e.g. BR).

## 1.1.0

- Migrated to *Manifest V3*, since Chrome and Edge no longer support Manifest V2.
- Caught up with YouTube's current HTML, which had broken most shortcuts:
    - Thumbnails are now mostly `yt-lockup-view-model`s: cycling works again on the video page's sidebar, search results, channels (now under `/@handle`) and playlists.
    - Ads and hidden thumbnails are skipped, and so are the thumbnails of the pages YouTube keeps hidden in the background after you navigate away from them.
    - Like, dislike, subscribe, description, comment box, "Play all" and notification buttons all have new selectors.
    - <kbd>Ctrl</kbd> + <kbd>y</kbd> now adds to Watch Later with a single press, for thumbnails and on video pages, through YouTube's new menus.
    - Unsubscribing goes through YouTube's new notifications menu; press <kbd>e</kbd> again to confirm.
- On video pages, the player now keeps the focus, so that YouTube's player shortcuts (e.g. <kbd>Space</kbd> or the arrows) always act on the video: clicks still work, but the focus then goes back to the player. Only <kbd>\\</kbd> takes the focus away (and gives it back).
    - Text fields, the player's own controls, open menus and dialogs, and the live chat keep the focus while you use them.
    - Going fullscreen no longer takes the focus away from the player.
- Fixed a few bugs:
    - The URL was read before YouTube's navigations finished, so thumbnails were often looked up with the previous page's selectors.
    - Channels with "watch" in their name were treated as video pages.
    - Going past the last thumbnail could go out of bounds.
    - Shortened links (<kbd>b</kbd>) kept the other URL parameters, making them invalid.
    - <kbd>=</kbd> navigated to `null` when the channel link wasn't found.
    - The player's decoration now reflects whether it is actually focused, and its listeners aren't added again on every navigation.
    - Highlighting a thumbnail no longer wipes YouTube's own inline styles from it.
- Migrated to Dart 3: null safety, `package:web` and `dart:js_interop` instead of the deprecated `dart:html` and `package:js`, and `package:lints` instead of `pedantic`.
- The build now uses `dart compile js`, and CI uses the official `setup-dart` action.

## 1.0.2

- More comprehensive fix to shortcuts still working when typing in an input field.
- Explicitly Excluded YouTube Studio from this extension.
- Now we can also unsubscribe from the channel.
- Playlists are also scrollable through the extension.
- Add videos to the Watch Later Playlist with <kbd>Ctrl</kbd> + <kbd>y</kbd>.
    - Access the Watch Later playlist through <kbd>Ctrl</kbd> + <kbd>.</kbd>.
- Global switch for the whole extension.
- Now the extension logo appears right next to the YouTube logo, signaling that the extension is on.

## 1.0.1

- Added a shortcut for *Picture-in-Picture* (PIP) (fixes #36).
- Separated player-related stuff into another object (`Player`) (fixes #66).
- Added interoperability with JS (`lib/src/utils/player_interop.dart`).
- Now going in or out of fullscreen toggles the active video element.

## 1.0.0

Hopefully this doesn't have any hidden bugs. All of the major core features have now been included. Take a look a previous (pre-)releases for more info on the history of development.

Some added features from the last beta version are:

- Now YouTube's video element has a decoration at the bottom for when it is or isn't the active HTML element.
    - This will help the user know when his keys will act on the document or the video element.
- Focusing on the comment box now uses <kbd>Ctrl</kbd> + <kbd>[</kbd> instead of <kbd>Ctrl</kbd> + <kbd>m</kbd>, which would conflict with muting the video.
    - <kbd>Ctrl</kbd> + <kbd>[</kbd> conflicts with a spherical video shortcut, but that will be solved in the future with #55.
- Added a shortcut for toggling the expansion of the description.
- Better, more performant event handling in page transitions.
- Better code overall.
- Documentation minor improvements.

## 0.1.0-beta

- New shortcuts, such as:
    - <kbd>Ctrl</kbd> + <kbd>m</kbd>: Focusing on the comment box.
    - <kbd>;</kbd>: Go to channel's page.
    - <kbd>\\</kbd>: Go to video's channel's page.
- More performance and less redundancy.
- Better Code and *Object-Oriented Design*.
    - Also features *immutability* &mdash; though not complete so far.
- Better and more simplified TDD.
- More complete `README.md`.

## 0.0.3-alpha

Features added:

- More performance when cycling through the thumbnails.
- History shortcut.
- Navigating to YouTube Home, History or a new thumbnail now can be done either directly or through a new tab &mdash; just modify it with <kbd>Ctrl</kbd>.
- Fixed the bug of having to double-press like/dislike/subscribe initially.
- Fixed the bug of disabling the shortcuts when editing a comment.
- Mac users can use <kbd>⌘</kbd> instead of <kbd>Ctrl</kbd> as a modifier.

## 0.0.2-alpha

First functional sketch.