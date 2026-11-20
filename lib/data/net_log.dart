import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class LogEntry {
  final DateTime time = DateTime.now();
  final String method, url;
  final int? status;
  final int ms;
  final String request, response;

  LogEntry(this.method, this.url, this.status, this.ms, this.request, this.response);

  bool get ok => status != null && status! < 400;
}

/// In-memory log of every backend call, shown in the "Network logs" screen
/// so users can verify exactly what the app sends and receives.
class NetLog extends ChangeNotifier {
  NetLog._();
  static final instance = NetLog._();

  final entries = <LogEntry>[];

  void add(LogEntry e) {
    entries.insert(0, e);
    if (entries.length > 200) entries.removeLast(); // ponytail: in-memory cap, persist if logs must survive restarts
    notifyListeners();
  }

  void clear() {
    entries.clear();
    notifyListeners();
  }
}

/// Secrets are masked: only the last 6 chars of tokens are shown, passwords never.
String _mask(Object? data) {
  Object? walk(Object? v, [String? key]) {
    if (v is Map) return {for (final e in v.entries) e.key: walk(e.value, '${e.key}')};
    if (v is List) return v.map(walk).toList();
    if (v is String && key != null) {
      if (key.contains('password')) return '••••••';
      if (key == 'access' || key == 'refresh') return '…${v.substring(v.length > 6 ? v.length - 6 : 0)}';
    }
    return v;
  }

  if (data == null || data == '') return '';
  return const JsonEncoder.withIndent('  ').convert(walk(data));
}

String _describe(Response r) {
  if (r.data is List<int>) {
    // Audio bytes: show the range headers instead of binary data.
    return [
      for (final h in ['content-type', 'content-range', 'accept-ranges'])
        if (r.headers.value(h) != null) '$h: ${r.headers.value(h)}',
    ].join('\n');
  }
  return _mask(r.data);
}

class NetLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra['startedAt'] = DateTime.now();
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _log(response.requestOptions, response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _log(err.requestOptions, err.response, err.message);
    handler.next(err);
  }

  void _log(RequestOptions o, Response? r, [String? error]) {
    final started = o.extra['startedAt'] as DateTime?;
    final auth = o.headers['Authorization'] as String?;
    final request = [
      if (auth != null) 'Authorization: Bearer …${auth.substring(auth.length - 6)}',
      _mask(o.data),
    ].where((s) => s.isNotEmpty).join('\n');
    NetLog.instance.add(
      LogEntry(
        o.method,
        o.uri.toString(),
        r?.statusCode,
        started == null ? 0 : DateTime.now().difference(started).inMilliseconds,
        request,
        r != null ? _describe(r) : (error ?? ''),
      ),
    );
  }
}
