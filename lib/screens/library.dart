import 'package:flutter/material.dart';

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
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('کتابخانه من'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'پلی‌لیست‌ها'),
              Tab(text: 'علاقه‌مندی‌ها'),
            ],
          ),
        ),
        body: const TabBarView(children: [PlaylistsTab(), _FavoritesTab()]),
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
