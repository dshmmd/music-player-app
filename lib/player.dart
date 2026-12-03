import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'data/api.dart';
import 'data/connection.dart';
import 'data/downloads.dart';
import 'data/models.dart';
import 'screens/player_screen.dart';
import 'track_widgets.dart';
import 'widgets.dart';

/// App-wide audio player. just_audio streams the server URLs with HTTP
/// range requests (206), and moves to the next queue item automatically.
class Player {
  Player._() {
    audio.currentIndexStream.listen((i) {
      if (i == null || i >= _queue.length) return;
      // The index is re-emitted on buffering changes; only react to a new track.
      if (_queue[i].id == current.value?.id) return;
      current.value = _queue[i];
      Api.instance.probeStream(_queue[i]);
    });
    // A stream that stops loading usually means the connection dropped.
    audio.playbackEventStream.listen(null, onError: (_) => ServerConnection.instance.lost());
  }
  static final instance = Player._();

  final equalizer = AndroidEqualizer();
  late final audio = AudioPlayer(audioPipeline: AudioPipeline(androidAudioEffects: [equalizer]));
  final current = ValueNotifier<Track?>(null);
  List<Track> _queue = [];

  Future<void> stop() async {
    await audio.stop();
    current.value = null;
  }

  Future<void> playQueue(List<Track> tracks, int index) async {
    _queue = List.of(tracks);
    await audio.setAudioSources([for (final t in _queue) _source(t)], initialIndex: index);
    audio.play();
  }

  /// Downloaded songs play from the phone; the rest stream from the server.
  AudioSource _source(Track t) {
    // Shown in the media notification and on the lock screen.
    final tag = MediaItem(
      id: t.id,
      title: t.title,
      artist: t.artist,
      album: t.album,
      duration: Duration(seconds: t.duration),
      artUri: t.coverUrl.isEmpty ? null : Uri.parse(t.coverUrl),
    );
    final downloads = Downloads.instance;
    if (downloads.has(t)) return AudioSource.file(downloads.audioFile(t).path, tag: tag);
    return AudioSource.uri(
      Uri.parse(t.streamUrl),
      // The server answers range requests fast but throttles plain GETs,
      // so always ask for a range (ExoPlayer omits it at position 0).
      headers: const {'Range': 'bytes=0-'},
      tag: tag,
    );
  }
}

/// Starts [tracks] from [index] and reports load errors to the user.
void playTracks(BuildContext context, List<Track> tracks, int index) {
  Player.instance.playQueue(tracks, index).catchError((_) {
    if (context.mounted) showMessage(context, 'پخش آهنگ ممکن نشد، اتصال را بررسی کنید');
  });
}

class PlayPauseButton extends StatelessWidget {
  const PlayPauseButton({super.key, this.size = 32, this.filled = false});
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final audio = Player.instance.audio;
    return StreamBuilder<PlayerState>(
      stream: audio.playerStateStream,
      builder: (context, s) {
        final state = s.data;
        final loading =
            state?.processingState == ProcessingState.loading || state?.processingState == ProcessingState.buffering;
        final playing = state?.playing ?? false;
        final icon = Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: size);
        if (loading && playing) {
          return SizedBox.square(
            dimension: size + 16,
            child: const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()),
          );
        }
        return filled
            ? IconButton.filled(iconSize: size, onPressed: playing ? audio.pause : audio.play, icon: icon)
            : IconButton(onPressed: playing ? audio.pause : audio.play, icon: icon);
      },
    );
  }
}

/// Compact player pinned above the bottom navigation while something plays.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final player = Player.instance;
    return ValueListenableBuilder<Track?>(
      valueListenable: player.current,
      builder: (context, track, _) {
        if (track == null) return const SizedBox.shrink();
        final scheme = Theme.of(context).colorScheme;
        return Material(
          color: scheme.surfaceContainerHigh,
          child: InkWell(
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const PlayerScreen())),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StreamBuilder<Duration>(
                  stream: player.audio.positionStream,
                  builder: (context, s) {
                    final total = player.audio.duration?.inMilliseconds ?? 0;
                    final pos = s.data?.inMilliseconds ?? 0;
                    return LinearProgressIndicator(value: total == 0 ? 0 : (pos / total).clamp(0, 1), minHeight: 2);
                  },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Cover(track.coverUrl, size: 44, radius: 8),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OneLine(track.title),
                            OneLine(track.artist, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      const PlayPauseButton(),
                      IconButton(
                        tooltip: 'بعدی',
                        onPressed: player.audio.hasNext ? player.audio.seekToNext : null,
                        icon: const Icon(Icons.skip_next_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
