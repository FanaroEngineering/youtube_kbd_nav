import 'package:test/test.dart' show expect, test;
import 'package:web/web.dart' show HTMLVideoElement;
import 'package:youtube_kbd_nav/youtube_kbd_nav.dart' show Shorts;

import 'utils.dart';

void main() {
  test('Plays and pauses the Short, and nothing else', () {
    // Muted, which browsers let play without the user doing anything.
    mount('''
      <div id="movie_player"><video muted></video></div>
      <div id="shorts-player"><video muted></video></div>
    ''');
    final HTMLVideoElement short =
        find('#shorts-player video') as HTMLVideoElement;
    // E.g. the video page that YouTube keeps hidden in the background.
    final HTMLVideoElement otherVideo =
        find('#movie_player video') as HTMLVideoElement;
    final Shorts shorts = Shorts();

    shorts.togglePlayback();
    expect(short.paused, false);

    shorts.togglePlayback();
    expect(short.paused, true);
    expect(otherVideo.paused, true);
  });

  test('Does nothing without a Short', () {
    mount('<div id="movie_player"><video muted></video></div>');

    Shorts().togglePlayback();

    expect((find('video') as HTMLVideoElement).paused, true);
  });
}
