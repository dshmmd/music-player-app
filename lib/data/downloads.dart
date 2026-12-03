import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'models.dart';

/// Songs saved on the phone for offline playback.
/// Each one is two files in the app folder: `<id>.mp3` (audio) and `<id>.json` (title, artist, ...).
class Downloads extends ChangeNotifier {
  Downloads._();
  static final instance = Downloads._();

  late Directory _dir;
  final tracks = <Track>[];
  final progress = <String, double>{}; // track id -> 0..1 while downloading

  Future<void> load() async {
    _dir = Directory('${(await getApplicationDocumentsDirectory()).path}/downloads');
    await _dir.create(recursive: true);
    for (final f in _dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json'))) {
      tracks.add(Track.fromJson(jsonDecode(await f.readAsString())));
    }
    notifyListeners();
  }

  File audioFile(Track t) => File('${_dir.path}/${t.id}.mp3');
  File _infoFile(Track t) => File('${_dir.path}/${t.id}.json');

  bool has(Track t) => tracks.any((d) => d.id == t.id);

  Future<void> download(Track t) async {
    if (has(t) || progress.containsKey(t.id)) return;
    progress[t.id] = 0;
    notifyListeners();
    try {
      // A plain Dio: the stream needs no token, and 8 MB of audio doesn't belong in the network log.
      // Like the player, ask for a range: the server throttles plain GETs.
      await Dio().download(
        t.streamUrl,
        audioFile(t).path,
        options: Options(headers: {'Range': 'bytes=0-'}),
        onReceiveProgress: (got, total) {
          if (total <= 0) return;
          progress[t.id] = got / total;
          notifyListeners();
        },
      );
      await _infoFile(t).writeAsString(jsonEncode(t.toJson()));
      tracks.add(t);
    } finally {
      progress.remove(t.id);
      notifyListeners();
    }
  }

  Future<void> delete(Track t) async {
    for (final f in [audioFile(t), _infoFile(t)]) {
      if (await f.exists()) await f.delete();
    }
    tracks.removeWhere((d) => d.id == t.id);
    notifyListeners();
  }
}
