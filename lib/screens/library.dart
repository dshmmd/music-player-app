import 'package:flutter/material.dart';

import '../data/downloads.dart';
import '../data/favorites.dart';
import '../data/models.dart';
import '../player.dart';
import '../track_widgets.dart';
import '../widgets.dart';
import 'playlist.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('کتابخانه من'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'پلی‌لیست‌ها'),
              Tab(text: 'علاقه‌مندی‌ها'),
              Tab(text: 'دانلودها'),
            ],
          ),
        ),
        body: const TabBarView(children: [PlaylistsTab(), _FavoritesTab(), _DownloadsTab()]),
      ),
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  const _FavoritesTab();

  @override
  Widget build(BuildContext context) {
    final favs = Favorites.instance;
    return ListenableBuilder(
      listenable: favs,
      builder: (context, _) => AsyncView(
        future: favs.loading,
        onRetry: favs.reload,
        isEmpty: (_) => favs.tracks.isEmpty,
        emptyIcon: Icons.favorite_border,
        emptyText: 'هنوز آهنگی را لایک نکرده‌ای',
        builder: (context, _) => RefreshIndicator(
          onRefresh: favs.load,
          child: ListView.builder(
            itemCount: favs.tracks.length,
            itemBuilder: (context, i) => TrackTile(
              favs.tracks[i],
              trailing: FavoriteButton(favs.tracks[i]),
              onTap: () => playTracks(context, favs.tracks, i),
            ),
          ),
        ),
      ),
    );
  }
}

/// Songs saved on the phone; they play even with no internet.
class _DownloadsTab extends StatelessWidget {
  const _DownloadsTab();

  @override
  Widget build(BuildContext context) {
    final downloads = Downloads.instance;
    return ListenableBuilder(
      listenable: downloads,
      builder: (context, _) {
        final tracks = downloads.tracks;
        if (tracks.isEmpty) {
          return const MessageView(
            icon: Icons.download_for_offline_outlined,
            text: 'آهنگی دانلود نکرده‌ای.\nاز صفحه پخش، دکمه دانلود را بزن.',
          );
        }
        return ListView.builder(
          itemCount: tracks.length,
          itemBuilder: (context, i) => TrackTile(
            tracks[i],
            trailing: IconButton(
              tooltip: 'حذف از دانلودها',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => downloads.delete(tracks[i]),
            ),
            onTap: () => playTracks(context, tracks, i),
          ),
        );
      },
    );
  }
}

/// Download button: arrow → progress circle → check mark.
class DownloadButton extends StatelessWidget {
  const DownloadButton(this.track, {super.key});
  final Track track;

  @override
  Widget build(BuildContext context) {
    final downloads = Downloads.instance;
    return ListenableBuilder(
      listenable: downloads,
      builder: (context, _) {
        final progress = downloads.progress[track.id];
        if (progress != null) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(value: progress > 0 ? progress : null, strokeWidth: 2.5),
            ),
          );
        }
        if (downloads.has(track)) {
          return const IconButton(tooltip: 'دانلود شده', onPressed: null, icon: Icon(Icons.download_done_rounded));
        }
        return IconButton(
          tooltip: 'دانلود برای پخش آفلاین',
          icon: const Icon(Icons.download_rounded),
          onPressed: () => downloads
              .download(track)
              .then(
                (_) => context.mounted ? showMessage(context, 'دانلود شد؛ بدون اینترنت هم پخش می‌شود') : null,
                onError: (_) => context.mounted ? showMessage(context, 'دانلود ناموفق بود، دوباره امتحان کن') : null,
              ),
        );
      },
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton(this.track, {super.key});
  final Track track;

  @override
  Widget build(BuildContext context) {
    final favs = Favorites.instance;
    return ListenableBuilder(
      listenable: favs,
      builder: (context, _) {
        final liked = favs.contains(track);
        return IconButton(
          tooltip: liked ? 'حذف از علاقه‌مندی‌ها' : 'افزودن به علاقه‌مندی‌ها',
          icon: Icon(
            liked ? Icons.favorite : Icons.favorite_border,
            color: liked ? Theme.of(context).colorScheme.primary : null,
          ),
          onPressed: () => favs.toggle(track).catchError((e) {
            if (context.mounted) showMessage(context, e);
          }),
        );
      },
    );
  }
}

/// Like + add-to-playlist buttons shown next to tracks in lists.
class TrackActions extends StatelessWidget {
  const TrackActions(this.track, {super.key});
  final Track track;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FavoriteButton(track),
        IconButton(
          tooltip: 'افزودن به پلی‌لیست',
          icon: const Icon(Icons.playlist_add),
          onPressed: () => showAddToPlaylist(context, track),
        ),
      ],
    );
  }
}
