class Track {
  final String id, title, artist, album, coverUrl, streamUrl;
  final int duration;
  bool isFavorite;

  Track.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      title = j['title'] ?? '',
      artist = j['artist'] ?? '',
      album = j['album'] ?? '',
      coverUrl = j['cover_url'] ?? '',
      streamUrl = j['stream_url'] ?? '',
      duration = j['duration'] ?? 0,
      isFavorite = j['is_favorite'] ?? false;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'artist': artist,
    'album': album,
    'cover_url': coverUrl,
    'stream_url': streamUrl,
    'duration': duration,
  };
}

class Playlist {
  final int id;
  final String name, description;
  final int trackCount;
  final List<Track> tracks;

  Playlist.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      name = j['name'] ?? '',
      description = j['description'] ?? '',
      trackCount = j['track_count'] ?? 0,
      tracks = [for (final t in j['tracks'] ?? []) Track.fromJson(t)];
}

class User {
  final String username, email;
  final String? displayName;
  final bool verified;

  User.fromJson(Map<String, dynamic> j)
    : username = j['username'] ?? '',
      email = j['email'] ?? '',
      displayName = j['display_name'],
      verified = j['is_verified'] ?? false;
}

String formatDuration(Duration d) {
  final s = d.inSeconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}
