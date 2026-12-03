import 'dart:math';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models.dart';
import '../player.dart';
import '../track_widgets.dart';
import '../widgets.dart';
import 'library.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = Player.instance;
    final audio = player.audio;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('در حال پخش'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'اکولایزر',
            onPressed: () => showModalBottomSheet(context: context, builder: (_) => const _EqualizerSheet()),
          ),
        ],
      ),
      body: ValueListenableBuilder<Track?>(
        valueListenable: player.current,
        builder: (context, track, _) {
          if (track == null) return const SizedBox.shrink();
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  const Spacer(),
                  LayoutBuilder(
                    builder: (context, c) => Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.25),
                            blurRadius: 40,
                          ),
                        ],
                      ),
                      child: Cover(track.coverUrl, size: min(c.maxWidth, 340), radius: 24),
                    ),
                  ),
                  const SizedBox(height: 28),
                  StreamBuilder<bool>(
                    stream: audio.playingStream,
                    builder: (context, s) => Equalizer(playing: s.data ?? false),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OneLine(track.title, style: text.titleLarge),
                            const SizedBox(height: 4),
                            OneLine('${track.artist} • ${track.album}', style: text.bodyMedium),
                          ],
                        ),
                      ),
                      DownloadButton(track),
                      FavoriteButton(track),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Timeline and transport controls stay left-to-right, like every media player.
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Column(
                      children: [
                        const _SeekBar(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            IconButton(
                              iconSize: 40,
                              tooltip: 'قبلی',
                              onPressed: audio.seekToPrevious,
                              icon: const Icon(Icons.skip_previous_rounded),
                            ),
                            const PlayPauseButton(size: 44, filled: true),
                            IconButton(
                              iconSize: 40,
                              tooltip: 'بعدی',
                              onPressed: audio.seekToNext,
                              icon: const Icon(Icons.skip_next_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SeekBar extends StatefulWidget {
  const _SeekBar();

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  double? _dragging; // ms while the user drags, so the thumb doesn't jump

  @override
  Widget build(BuildContext context) {
    final audio = Player.instance.audio;
    return StreamBuilder<Duration>(
      stream: audio.positionStream,
      builder: (context, s) {
        final total = (audio.duration ?? Duration.zero).inMilliseconds.toDouble();
        final pos = (_dragging ?? s.data?.inMilliseconds.toDouble() ?? 0).clamp(0, max(total, 1)).toDouble();
        return Column(
          children: [
            Slider(
              value: pos,
              max: max(total, 1),
              onChanged: (v) => setState(() => _dragging = v),
              onChangeEnd: (v) {
                audio.seek(Duration(milliseconds: v.round()));
                setState(() => _dragging = null);
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatDuration(Duration(milliseconds: pos.round()))),
                  Text(formatDuration(Duration(milliseconds: total.round()))),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Animated equalizer bars; they settle down when playback pauses.
class Equalizer extends StatefulWidget {
  const Equalizer({super.key, required this.playing});
  final bool playing;

  @override
  State<Equalizer> createState() => _EqualizerState();
}

class _EqualizerState extends State<Equalizer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didUpdateWidget(Equalizer old) {
    super.didUpdateWidget(old);
    widget.playing ? _c.repeat() : _c.stop();
  }

  @override
  void initState() {
    super.initState();
    if (widget.playing) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 36,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 16; i++)
              Container(
                width: 5,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                height: widget.playing
                    ? 6 + 30 * (0.5 + 0.5 * sin(_c.value * 2 * pi * (1 + i % 3) + i * 1.3)).abs()
                    : 6,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Real equalizer: one slider per band the device reports (Android only).
class _EqualizerSheet extends StatelessWidget {
  const _EqualizerSheet();

  @override
  Widget build(BuildContext context) {
    final eq = Player.instance.equalizer;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StreamBuilder<bool>(
              stream: eq.enabledStream,
              builder: (context, s) =>
                  SwitchListTile(title: const Text('اکولایزر'), value: s.data ?? false, onChanged: eq.setEnabled),
            ),
            FutureBuilder<AndroidEqualizerParameters>(
              future: eq.parameters,
              builder: (context, s) {
                final p = s.data;
                if (p == null) return const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator());
                // Low to high frequencies, left to right, like any equalizer.
                return Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    children: [
                      for (final band in p.bands)
                        Expanded(
                          child: Column(
                            children: [
                              SizedBox(
                                height: 180,
                                child: RotatedBox(
                                  quarterTurns: -1,
                                  child: StreamBuilder<double>(
                                    stream: band.gainStream,
                                    builder: (context, g) => Slider(
                                      min: p.minDecibels,
                                      max: p.maxDecibels,
                                      value: g.data ?? band.gain,
                                      onChanged: band.setGain,
                                    ),
                                  ),
                                ),
                              ),
                              Text(_hz(band.centerFrequency), style: Theme.of(context).textTheme.labelSmall),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _hz(double f) => f >= 1000 ? '${(f / 1000).round()}k' : '${f.round()}';
