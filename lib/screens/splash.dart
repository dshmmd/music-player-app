import 'package:flutter/material.dart';

import '../biometric.dart';
import '../data/session.dart';
import '../data/settings.dart';
import '../device_check.dart';
import 'auth.dart';
import 'lock.dart';
import 'onboarding.dart';
import 'shell.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [scheme.primary, scheme.tertiary]),
        boxShadow: [BoxShadow(color: scheme.primary.withValues(alpha: 0.4), blurRadius: 32)],
      ),
      child: Icon(Icons.graphic_eq_rounded, size: size * 0.55, color: scheme.onPrimary),
    );
  }
}

/// Logo screen that decides where the app starts.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final device = checkDevice();
    await Future.delayed(const Duration(milliseconds: 1200));
    final Widget next;
    if (!Settings.instance.onboardingSeen) {
      next = const OnboardingScreen();
    } else if (!Session.instance.isLoggedIn) {
      next = const LoginScreen();
    } else if (await Biometric.enabled) {
      next = const LockScreen();
    } else {
      next = const HomeShell();
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => next,
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      ),
    );
    final status = await device;
    if (!status.secure && navigator.mounted) {
      showDialog(
        context: navigator.context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.gpp_maybe_outlined, size: 40),
          title: const Text('هشدار امنیتی'),
          content: Text(
            '${status.rooted ? 'دستگاه شما روت شده است' : 'برنامه روی شبیه‌ساز اجرا شده است'}؛ '
            'امنیت اطلاعات حساب روی این دستگاه تضمین نمی‌شود.',
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('متوجه شدم'))],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(size: 112),
            const SizedBox(height: 24),
            Text('Soundify', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('موسیقی، همیشه همراه تو'),
          ],
        ),
      ),
    );
  }
}
