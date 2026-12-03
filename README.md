# Soundify

Online music streaming app for Android, built with Flutter for the Mobile Programming midterm.
It talks to the course backend at `https://soundify.easyfound.ir/api/v1`.

## Features

- **Auth**: register, login, email OTP verification with resend countdown, two-step password reset
- **Session**: access/refresh tokens in `flutter_secure_storage` (never SharedPreferences); a Dio
  interceptor refreshes expired tokens transparently
- **Biometric login** (fingerprint/face) and **device security check** (root / emulator)
- **Catalog**: featured tracks, full list with sort categories, live search with debounce
- **Library**: favorites (optimistic like/unlike) and playlist CRUD (create, edit, delete, add/remove tracks)
- **Player**: HTTP range streaming (206), auto-next, mini player, full-screen player with equalizer,
  background playback with notification and lock-screen controls
- **Network log**: every backend request/response with status and timing (tokens and passwords masked),
  available from the home screen and the profile
- Persian RTL UI, dark/light theme, onboarding on first launch, splash screen

## Requirements

- Flutter 3.47 (Dart 3.13+)
- Android SDK, JDK 17
- An Android device or emulator (Android 7.0+)

## Run

```bash
flutter pub get
flutter run
```

Build a release APK (arm64-v8a):

```bash
flutter build apk --release --target-platform android-arm64
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.

Release builds are signed with the keystore described in `android/key.properties` if it exists,
otherwise with the debug key.

## CI / releases

`.github/workflows/android.yml` analyzes and builds the release APK on every push and pull request.
To publish a release, push a tag (`git tag v1.0.0 && git push origin v1.0.0`) or run the workflow
manually from the Actions tab with a version. The signed `app-release.apk` is attached to the
GitHub release.

Signing uses these repository secrets: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`.

## Project structure

```
lib/
  main.dart            app entry, theme, RTL locale
  data/                API client (Dio), session, models, favorites, settings, network log
  player.dart          just_audio player + mini player
  biometric.dart       local_auth wrapper
  device_check.dart    root / emulator detection
  screens/             splash, onboarding, auth, home, search, library, playlist, player, profile, logs
```

## Libraries

| Package | Used for |
|---|---|
| `dio` | HTTP client, interceptors, timeouts |
| `flutter_secure_storage` | encrypted token storage |
| `shared_preferences` | onboarding flag, theme, biometric preference |
| `just_audio` | streaming playback |
| `just_audio_background` | background playback and media notification |
| `local_auth` | fingerprint / face login |
| `device_info_plus` | emulator and build-tag checks |
| `flutter_localizations` | Persian locale and RTL |

Font: [Vazirmatn](https://github.com/rastikerdar/vazirmatn) (SIL Open Font License), bundled in `assets/fonts`.
