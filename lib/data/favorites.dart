import 'package:flutter/foundation.dart';

import 'api.dart';
import 'models.dart';

/// Single source of truth for liked tracks, so every heart icon in the app
/// updates together. Toggles are optimistic and rolled back on failure.
class Favorites extends ChangeNotifier {
  Favorites._();
  static final instance = Favorites._();

  List<Track> tracks = [];
  late Future<void> loading = load();

  bool contains(Track t) => tracks.any((f) => f.id == t.id);

  Future<void> load() async {
    tracks = await Api.instance.favorites();
    notifyListeners();
  }

  void reload() {
    loading = load();
    notifyListeners();
  }

  Future<void> toggle(Track t) async {
    final liked = contains(t);
    final before = List.of(tracks);
    liked ? tracks.removeWhere((f) => f.id == t.id) : tracks.insert(0, t);
    notifyListeners();
    try {
      liked ? await Api.instance.removeFavorite(t.id) : await Api.instance.addFavorite(t.id);
    } on ApiException catch (e) {
      if (e.code == 'already_favorited') return;
      tracks = before;
      notifyListeners();
      rethrow;
    }
  }
}
