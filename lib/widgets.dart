import 'dart:async';

import 'package:flutter/material.dart';

import 'data/connection.dart';

void showMessage(BuildContext context, Object message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$message')));
}

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(String? v) => _emailRe.hasMatch(v?.trim() ?? '') ? null : 'ایمیل معتبر وارد کنید';

String? validatePassword(String? v) => (v ?? '').length >= 8 ? null : 'رمز عبور حداقل ۸ کاراکتر باشد';

/// Button that stays disabled while a countdown runs (used for OTP resend).
class CountdownButton extends StatefulWidget {
  const CountdownButton({super.key, required this.onPressed, this.seconds = 60, this.startRunning = true});
  final Future<bool> Function() onPressed;
  final int seconds;
  final bool startRunning;

  @override
  State<CountdownButton> createState() => _CountdownButtonState();
}

class _CountdownButtonState extends State<CountdownButton> {
  Timer? _timer;
  int _left = 0;

  @override
  void initState() {
    super.initState();
    if (widget.startRunning) _start();
  }

  void _start() {
    _left = widget.seconds;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: _left > 0
          ? null
          : () async {
              if (await widget.onPressed()) setState(_start);
            },
      child: Text(_left > 0 ? 'ارسال مجدد کد تا $_left ثانیه' : 'ارسال مجدد کد'),
    );
  }
}

/// Filled button that shows a spinner while [onPressed] runs.
class BusyButton extends StatefulWidget {
  const BusyButton({super.key, required this.label, required this.onPressed});
  final String label;
  final Future<void> Function() onPressed;

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: _busy
          ? null
          : () async {
              setState(() => _busy = true);
              try {
                await widget.onPressed();
              } finally {
                if (mounted) setState(() => _busy = false);
              }
            },
      child: _busy
          ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
          : Text(widget.label),
    );
  }
}

/// One-line label that takes its direction from its own text, so English
/// titles get the "…" at their end inside the RTL layout.
class OneLine extends StatelessWidget {
  const OneLine(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final persian = RegExp(r'^[^A-Za-z؀-ۿ]*[؀-ۿ]').hasMatch(text);
    return Text(
      text,
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textDirection: persian ? TextDirection.rtl : TextDirection.ltr,
      textAlign: TextAlign.right,
    );
  }
}

/// Small bar above every screen while the server is unreachable.
/// It pushes the app down instead of covering it, so app bar buttons stay usable.
class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ValueListenableBuilder<bool>(
      valueListenable: ServerConnection.instance.online,
      builder: (context, online, _) {
        if (online) return child;
        return Column(
          children: [
            Material(
              color: colors.errorContainer,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: colors.onErrorContainer),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'ارتباط با سرور قطع شده، در حال تلاش دوباره...',
                        style: TextStyle(color: colors.onErrorContainer, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // The banner already covers the status bar, so the screen below doesn't need that space.
            Expanded(
              child: MediaQuery.removePadding(context: context, removeTop: true, child: child),
            ),
          ],
        );
      },
    );
  }
}

/// Calls [onReconnect] when the server becomes reachable again, so error screens reload by themselves.
class RetryOnReconnect extends StatefulWidget {
  const RetryOnReconnect({super.key, required this.onReconnect, required this.child});
  final VoidCallback onReconnect;
  final Widget child;

  @override
  State<RetryOnReconnect> createState() => _RetryOnReconnectState();
}

class _RetryOnReconnectState extends State<RetryOnReconnect> {
  final _online = ServerConnection.instance.online;

  void _changed() {
    if (_online.value) widget.onReconnect();
  }

  @override
  void initState() {
    super.initState();
    _online.addListener(_changed);
  }

  @override
  void dispose() {
    _online.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
