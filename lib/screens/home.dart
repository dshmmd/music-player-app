import 'package:flutter/material.dart';

import '../data/api.dart';
import '../data/models.dart';
import '../player.dart';
import '../track_widgets.dart';
import 'library.dart';
import 'logs.dart';

const _categories = {
  '-created_at': 'تازه‌ترین‌ها',
  'title': 'الفبایی',
  'duration': 'کوتاه‌ترین‌ها',
  '-duration': 'طولانی‌ترین‌ها',
};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _api = Api.instance;
  String _ordering = _categories.keys.first;
  late Future<List<Track>> _featured = _api.featured();
  late Future<List<Track>> _tracks = _api.tracks(ordering: _ordering);

  void _reload() => setState(() {
    _featured = _api.featured();
    _tracks = _api.tracks(ordering: _ordering);
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Soundify', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'گزارش ارتباط با سرور',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LogsScreen())),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Text('منتخب‌ها', style: text.titleLarge),
            ),
            SizedBox(
              height: 210,
              child: AsyncView(
                future: _featured,
                onRetry: _reload,
                isEmpty: (l) => l.isEmpty,
                builder: (context, tracks) => ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: tracks.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) => _FeaturedCard(tracks[i], () => playTracks(context, tracks, i)),
                ),
              ),
            ),
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  for (final c in _categories.entries)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(c.value),
                        selected: _ordering == c.key,
                        onSelected: (_) => setState(() {
                          _ordering = c.key;
                          _tracks = _api.tracks(ordering: _ordering);
                        }),
                      ),
                    ),
                ],
              ),
            ),
            AsyncView(
              future: _tracks,
              onRetry: _reload,
              isEmpty: (l) => l.isEmpty,
              builder: (context, tracks) => Column(
                children: [
                  for (final (i, t) in tracks.indexed)
                    TrackTile(t, trailing: TrackActions(t), onTap: () => playTracks(context, tracks, i)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard(this.track, this.onTap);
  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Cover(track.coverUrl, size: 150, radius: 16),
            const SizedBox(height: 8),
            Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
