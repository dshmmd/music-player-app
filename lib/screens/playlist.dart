import 'package:flutter/material.dart';

import '../data/api.dart';
import '../data/models.dart';
import '../player.dart';
import '../track_widgets.dart';
import '../widgets.dart';

final _api = Api.instance;

/// Name/description dialog used for both create and edit.
Future<(String, String)?> _playlistDialog(BuildContext context, {Playlist? initial}) {
  final name = TextEditingController(text: initial?.name);
  final desc = TextEditingController(text: initial?.description);
  return showDialog<(String, String)>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(initial == null ? 'پلی‌لیست جدید' : 'ویرایش پلی‌لیست'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'نام'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: desc,
            decoration: const InputDecoration(labelText: 'توضیحات'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: () {
            if (name.text.trim().isNotEmpty) Navigator.pop(context, (name.text.trim(), desc.text.trim()));
          },
          child: const Text('ذخیره'),
        ),
      ],
    ),
  );
}

/// Bottom sheet that adds [track] to one of the user's playlists.
Future<void> showAddToPlaylist(BuildContext context, Track track) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SizedBox(
      height: 360,
      child: AsyncView(
        future: _api.playlists(),
        onRetry: () {},
        isEmpty: (l) => l.isEmpty,
        emptyText: 'اول از کتابخانه یک پلی‌لیست بساز',
        builder: (_, playlists) => ListView(
          children: [
            for (final p in playlists)
              ListTile(
                leading: const Icon(Icons.queue_music),
                title: Text(p.name),
                subtitle: Text('${p.trackCount} آهنگ'),
                onTap: () async {
                  Navigator.pop(sheet);
                  try {
                    await _api.addToPlaylist(p.id, track.id);
                    if (context.mounted) showMessage(context, 'به «${p.name}» اضافه شد');
                  } on ApiException catch (e) {
                    if (context.mounted) showMessage(context, e);
                  }
                },
              ),
          ],
        ),
      ),
    ),
  );
}

class PlaylistsTab extends StatefulWidget {
  const PlaylistsTab({super.key});

  @override
  State<PlaylistsTab> createState() => _PlaylistsTabState();
}

class _PlaylistsTabState extends State<PlaylistsTab> {
  late Future<List<Playlist>> _playlists = _api.playlists();

  void _reload() => setState(() => _playlists = _api.playlists());

  Future<void> _create() async {
    final result = await _playlistDialog(context);
    if (result == null) return;
    try {
      await _api.createPlaylist(result.$1, result.$2);
      _reload();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: const Text('پلی‌لیست جدید'),
      ),
      body: AsyncView(
        future: _playlists,
        onRetry: _reload,
        isEmpty: (l) => l.isEmpty,
        emptyIcon: Icons.queue_music,
        emptyText: 'هنوز پلی‌لیستی نساخته‌ای',
        builder: (context, playlists) => RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              for (final p in playlists)
                ListTile(
                  leading: CircleAvatar(child: const Icon(Icons.queue_music)),
                  title: Text(p.name),
                  subtitle: Text(
                    p.description.isEmpty ? '${p.trackCount} آهنگ' : p.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () async {
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlaylistScreen(id: p.id)));
                    _reload();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key, required this.id});
  final int id;

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  late Future<Playlist> _playlist = _api.playlist(widget.id);

  void _reload() => setState(() => _playlist = _api.playlist(widget.id));

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      _reload();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    }
  }

  Future<void> _edit(Playlist p) async {
    final result = await _playlistDialog(context, initial: p);
    if (result != null) await _run(() => _api.updatePlaylist(p.id, result.$1, result.$2));
  }

  Future<void> _delete(Playlist p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف پلی‌لیست'),
        content: Text('«${p.name}» حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _api.deletePlaylist(p.id);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _playlist,
      builder: (context, s) {
        final p = s.data;
        return Scaffold(
          bottomNavigationBar: const MiniPlayer(),
          appBar: AppBar(
            title: Text(p?.name ?? ''),
            actions: [
              if (p != null) ...[
                IconButton(tooltip: 'ویرایش', icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(p)),
                IconButton(tooltip: 'حذف', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(p)),
              ],
            ],
          ),
          body: AsyncView(
            future: _playlist,
            onRetry: _reload,
            isEmpty: (p) => p.tracks.isEmpty,
            emptyText: 'این پلی‌لیست خالی است.\nاز منوی هر آهنگ آن را اضافه کن',
            builder: (context, p) => ListView(
              children: [
                if (p.description.isNotEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(p.description)),
                for (final (i, t) in p.tracks.indexed)
                  TrackTile(
                    t,
                    onTap: () => playTracks(context, p.tracks, i),
                    trailing: IconButton(
                      tooltip: 'حذف از پلی‌لیست',
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () => _run(() => _api.removeFromPlaylist(p.id, t.id)),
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
