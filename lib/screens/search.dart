import 'dart:async';

import 'package:flutter/material.dart';

import '../data/api.dart';
import '../data/models.dart';
import '../player.dart';
import '../track_widgets.dart';
import 'library.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  Timer? _debounce;
  String _query = '';
  Future<List<Track>>? _results;

  /// Waits until typing pauses before hitting the server.
  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _search(value.trim()));
  }

  void _search(String q) => setState(() {
    _query = q;
    _results = q.isEmpty ? null : Api.instance.tracks(q: q);
  });

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        title: TextField(
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(hintText: 'نام آهنگ یا خواننده…', prefixIcon: Icon(Icons.search)),
        ),
      ),
      body: _results == null
          ? const MessageView(icon: Icons.manage_search, text: 'آهنگ یا خواننده مورد نظرت را جستجو کن')
          : AsyncView(
              loadingText: 'در حال جستجو… جستجوی آهنگ‌های جدید ممکن است کمی طول بکشد',
              future: _results!,
              onRetry: () => _search(_query),
              isEmpty: (l) => l.isEmpty,
              emptyText: 'نتیجه‌ای برای «$_query» پیدا نشد',
              builder: (context, tracks) => ListView.builder(
                itemCount: tracks.length,
                itemBuilder: (context, i) => TrackTile(
                  tracks[i],
                  trailing: TrackActions(tracks[i]),
                  onTap: () => playTracks(context, tracks, i),
                ),
              ),
            ),
    );
  }
}
