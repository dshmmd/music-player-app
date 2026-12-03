import 'package:flutter/material.dart';

import 'data/models.dart';
import 'widgets.dart';

class Cover extends StatelessWidget {
  const Cover(this.url, {super.key, this.size = 52, this.radius = 10});
  final String url;
  final double size, radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(Icons.music_note, size: size / 2),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.isEmpty
          ? placeholder
          : Image.network(url, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder),
    );
  }
}

class TrackTile extends StatelessWidget {
  const TrackTile(this.track, {super.key, this.onTap, this.trailing});
  final Track track;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Cover(track.coverUrl),
      title: OneLine(track.title),
      subtitle: OneLine('${track.artist} • ${track.album}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(formatDuration(Duration(seconds: track.duration)), style: Theme.of(context).textTheme.bodySmall),
          ?trailing,
        ],
      ),
    );
  }
}

/// Loading / error-with-retry / empty / data states for a single future.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.future,
    required this.onRetry,
    required this.builder,
    this.isEmpty,
    this.emptyText = 'چیزی پیدا نشد',
    this.emptyIcon = Icons.music_off_outlined,
    this.loadingText,
  });

  final Future<T> future;
  final VoidCallback onRetry;
  final Widget Function(BuildContext, T) builder;
  final bool Function(T)? isEmpty;
  final String emptyText;
  final IconData emptyIcon;
  final String? loadingText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, s) {
        if (s.connectionState != ConnectionState.done) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  if (loadingText != null) ...[
                    const SizedBox(height: 16),
                    Text(loadingText!, textAlign: TextAlign.center),
                  ],
                ],
              ),
            ),
          );
        }
        if (s.hasError) {
          return RetryOnReconnect(
            onReconnect: onRetry,
            child: MessageView(
              icon: Icons.wifi_off_rounded,
              text: '${s.error}',
              action: FilledButton.tonalIcon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('تلاش مجدد'),
              ),
            ),
          );
        }
        final data = s.data as T;
        if (isEmpty?.call(data) ?? false) return MessageView(icon: emptyIcon, text: emptyText);
        return builder(context, data);
      },
    );
  }
}

class MessageView extends StatelessWidget {
  const MessageView({super.key, required this.icon, required this.text, this.action});
  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
