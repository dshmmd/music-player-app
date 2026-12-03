# Soundify

A Flutter music streaming app for Android (Mobile Programming midterm).
It uses the course server: `https://soundify.easyfound.ir/api/v1`.

## Run it

You need Flutter 3.47+ (Dart 3.13+), JDK 17 and an Android phone or emulator (Android 7+).

```bash
flutter pub get
flutter run
```

Release APK for phones (arm64-v8a):

```bash
flutter build apk --release --target-platform android-arm64
```

The file is `build/app/outputs/flutter-apk/app-release.apk`.
Ready-made APKs are on the [Releases page](https://github.com/dshmmd/music-player-app/releases).

## What it does

- **Account**: sign up, log in, email code (OTP) with a resend timer, forgot password
- **Security**: tokens in encrypted storage, automatic token refresh, fingerprint login, root/emulator check
- **Music**: featured songs, sorting, live search, favorites, playlists (create, edit, delete, add/remove songs)
- **Player**: streaming, next/previous, seek bar, auto-next, mini player, full-screen player, equalizer
- **Background**: keeps playing with the screen off, controls in the notification and on the lock screen
- **Offline**: download songs and play them without internet
- **Connection**: a banner when the server is unreachable, with automatic retries
- **Extras**: server request log, dark/light theme, Persian right-to-left layout, first-run intro

## Code map

```
lib/
  main.dart            starts the app: theme, Persian layout, connection banner
  player.dart          the music player and the mini player
  widgets.dart         small shared widgets (buttons, banner, ...)
  track_widgets.dart   song row, cover, loading/error/empty views
  biometric.dart       fingerprint check
  device_check.dart    root / emulator check
  data/
    api.dart           every server call (Dio), token refresh, error messages
    session.dart       saves tokens in secure storage
    connection.dart    notices when the server is unreachable and retries
    downloads.dart     saves songs on the phone
    favorites.dart     liked songs
    net_log.dart       records server requests for the log screen
    models.dart        Track, Playlist, User
    settings.dart      theme and first-run flag
  screens/             one file per screen (login, home, search, library, player, profile, ...)
```

How a request works: a screen calls `Api.instance` → Dio adds the token → if the
server says 401, the app refreshes the token once and repeats the request → the
answer comes back as a `Track`/`Playlist`, or as a Persian error message.

## Libraries

| Package | Used for |
|---|---|
| `dio` | server calls, interceptors, timeouts, downloads |
| `flutter_secure_storage` | encrypted token storage |
| `shared_preferences` | theme, first-run flag, fingerprint setting |
| `just_audio` | streaming playback and equalizer |
| `just_audio_background` | background playback and media notification |
| `local_auth` | fingerprint / face login |
| `device_info_plus` | emulator and build checks |
| `connectivity_plus` | noticing when the phone loses its network |
| `path_provider` | folder for downloaded songs |
| `flutter_localizations` | Persian language and right-to-left layout |

Font: [Vazirmatn](https://github.com/rastikerdar/vazirmatn) (SIL Open Font License), in `assets/fonts`.

## Building releases on GitHub

`.github/workflows/android.yml` checks and builds the APK on every push.
Pushing a tag like `v1.2.0` also publishes a GitHub release with the signed APK.
Signing uses the repository secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD`.
