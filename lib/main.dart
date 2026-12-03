import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'data/connection.dart';
import 'data/downloads.dart';
import 'data/session.dart';
import 'data/settings.dart';
import 'player.dart';
import 'screens/auth.dart';
import 'screens/splash.dart';
import 'widgets.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.dshmmd.soundify.playback',
    androidNotificationChannelName: 'پخش موسیقی',
    androidNotificationOngoing: true,
  );
  await Settings.instance.load();
  await Session.instance.load();
  await Downloads.instance.load();
  ServerConnection.instance.start();
  // Logout or a rejected refresh token always lands back on the login page.
  Session.instance.addListener(() {
    if (Session.instance.isLoggedIn) return;
    Player.instance.stop();
    navigatorKey.currentState?.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  });
  runApp(const SoundifyApp());
}

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF7C5CFF), brightness: brightness);
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Vazirmatn',
    scaffoldBackgroundColor: brightness == Brightness.dark ? const Color(0xFF0F0F14) : null,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

class SoundifyApp extends StatelessWidget {
  const SoundifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) => MaterialApp(
        title: 'Soundify',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        // Persian locale gives right-to-left layout everywhere.
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: Settings.instance.themeMode,
        home: const SplashScreen(),
        // The connection banner sits above every screen.
        builder: (context, child) => ConnectionBanner(child: child!),
      ),
    );
  }
}
