import 'package:flutter/material.dart';

import '../biometric.dart';
import '../data/api.dart';
import 'shell.dart';

/// Biometric login: the saved session is opened only after a fingerprint/face match.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    if (await Biometric.authenticate('برای ورود به Soundify هویت خود را تأیید کنید') && mounted) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeShell()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.fingerprint_rounded, size: 120, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 24),
              Text('ورود با اثر انگشت', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              const Text('برای باز کردن حساب، حسگر بیومتریک را لمس کنید', textAlign: TextAlign.center),
              const SizedBox(height: 40),
              FilledButton.icon(
                onPressed: _unlock,
                icon: const Icon(Icons.fingerprint),
                label: const Text('تأیید هویت'),
              ),
              const SizedBox(height: 12),
              // Falling back to password ends the stored session.
              TextButton(onPressed: Api.instance.logout, child: const Text('ورود با ایمیل و رمز عبور')),
            ],
          ),
        ),
      ),
    );
  }
}
