import 'dart:async';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import 'api.dart';

/// Is the server reachable? When the link drops (the phone loses its network,
/// or a request can't connect) we retry with growing waits: 2, 4, 8, 16, 30, 30 ... seconds.
/// The UI shows a banner while [online] is false.
class ServerConnection {
  ServerConnection._();
  static final instance = ServerConnection._();

  final online = ValueNotifier(true);
  Timer? _timer;
  int _attempt = 0;

  void start() {
    Connectivity().onConnectivityChanged.listen((result) {
      if (result.contains(ConnectivityResult.none)) {
        lost();
      } else if (!online.value) {
        _check(); // network is back, try right away
      }
    });
  }

  void lost() {
    if (!online.value) return;
    online.value = false;
    _attempt = 0;
    _scheduleRetry();
  }

  void _scheduleRetry() {
    _timer?.cancel();
    _timer = Timer(Duration(seconds: min(30, 2 << _attempt)), _check);
  }

  Future<void> _check() async {
    _timer?.cancel();
    try {
      await Api.instance.ping();
      online.value = true;
    } catch (_) {
      _attempt++;
      _scheduleRetry();
    }
  }
}
