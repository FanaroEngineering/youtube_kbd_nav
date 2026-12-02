import 'shortcut.dart' show Shortcut;

enum CommandGroup {
  general('General'),
  thumbnails('Thumbnails'),
  pages('Pages'),
  videoPage('Videos and Shorts'),
  shorts('Shorts');

  final String label;

  const CommandGroup(this.label);
}

/// Everything the extension's shortcuts can do.
enum Command {
  toggleExtension(
    'toggle-extension',
    'Turn the extension on or off',
    CommandGroup.general,
    Shortcut('/', ctrl: true),
    worksWhileTyping: true,
  ),
  notifications(
    'notifications',
    'Open the notifications',
    CommandGroup.general,
    Shortcut('y'),
  ),

  nextThumbnail(
    'next-thumbnail',
    'Select the next thumbnail',
    CommandGroup.thumbnails,
    // Shift + Z: z and x were also used by other extensions.
    Shortcut('Z'),
  ),
  previousThumbnail(
    'previous-thumbnail',
    'Select the previous thumbnail',
    CommandGroup.thumbnails,
    Shortcut('X'),
  ),
  openThumbnail(
    'open-thumbnail',
    'Open the selected thumbnail',
    CommandGroup.thumbnails,
    Shortcut('Enter'),
    opensPage: true,
  ),
  thumbnailChannel(
    'thumbnail-channel',
    "Go to the selected thumbnail's channel",
    CommandGroup.thumbnails,
    Shortcut(';'),
    opensPage: true,
  ),
  addToWatchLater(
    'add-to-watch-later',
    'Add the selected thumbnail (or the video) to Watch Later',
    CommandGroup.thumbnails,
    Shortcut('y', ctrl: true),
  ),

  home(
    'home',
    "Go to YouTube's home page",
    CommandGroup.pages,
    Shortcut('q'),
    opensPage: true,
  ),
  history(
    'history',
    'Go to your history',
    CommandGroup.pages,
    Shortcut('h'),
    opensPage: true,
  ),
  watchLater(
    'watch-later',
    'Go to the Watch Later playlist (or play it)',
    CommandGroup.pages,
    Shortcut('.'),
    opensPage: true,
  ),

  subscribe(
    'subscribe',
    'Subscribe to the channel (or unsubscribe)',
    CommandGroup.videoPage,
    Shortcut('u'),
  ),
  like(
    'like',
    'Like the video',
    CommandGroup.videoPage,
    // Shift + V, like the next few, to stay clear of other extensions'
    // shortcuts.
    Shortcut('V'),
  ),
  dislike(
    'dislike',
    'Dislike the video',
    CommandGroup.videoPage,
    Shortcut('n'),
  ),
  copyShortLink(
    'copy-short-link',
    "Copy the video's short link",
    CommandGroup.videoPage,
    Shortcut('b'),
  ),
  commentBox(
    'comment-box',
    'Focus on the comment box (or leave it)',
    CommandGroup.videoPage,
    Shortcut('[', ctrl: true),
    worksWhileTyping: true,
  ),
  description(
    'description',
    'Expand the description (or collapse it)',
    CommandGroup.videoPage,
    Shortcut(']', ctrl: true),
  ),
  videoChannel(
    'video-channel',
    "Go to the video's channel",
    CommandGroup.videoPage,
    Shortcut('+'), // Shift + = on most keyboards
    opensPage: true,
  ),
  playerFocus(
    'player-focus',
    "Release the player's focus (or restore it)",
    CommandGroup.videoPage,
    Shortcut(r'\'),
  ),
  pictureInPicture(
    'picture-in-picture',
    'Toggle Picture-in-Picture',
    CommandGroup.videoPage,
    Shortcut('W'),
  ),

  shortsPlayback(
    'shorts-playback',
    'Play or pause the Short',
    CommandGroup.shorts,
    Shortcut(' '),
  );

  /// How it's identified in the settings, which outlive renames.
  final String id;
  final String label;
  final CommandGroup group;
  final Shortcut defaultShortcut;

  /// Whether it navigates to a page, which it can then also open in a new tab
  /// with the new tab modifier (see [Shortcut.hasNewTabModifier]).
  final bool opensPage;

  /// Whether it also works while typing (e.g. in the comment box), as long as
  /// its shortcut has a modifier (otherwise it would get in the way of
  /// typing).
  final bool worksWhileTyping;

  const Command(
    this.id,
    this.label,
    this.group,
    this.defaultShortcut, {
    this.opensPage = false,
    this.worksWhileTyping = false,
  });

  static Command? byId(String id) =>
      values.where((Command command) => command.id == id).firstOrNull;
}
