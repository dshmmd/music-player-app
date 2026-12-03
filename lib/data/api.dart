import 'package:dio/dio.dart';

import 'connection.dart';
import 'models.dart';
import 'net_log.dart';
import 'session.dart';

const baseUrl = 'https://soundify.easyfound.ir/api/v1';

class ApiException implements Exception {
  final String code, message;
  ApiException(this.code, this.message);
  @override
  String toString() => message;
}

/// Persian messages for the server error codes the UI can hit.
const _messages = {
  'invalid_credentials': 'ایمیل یا رمز عبور اشتباه است',
  'account_not_verified': 'حساب شما هنوز تأیید نشده است',
  'email_already_exists': 'این ایمیل قبلاً ثبت شده است',
  'username_already_exists': 'این نام کاربری قبلاً ثبت شده است',
  'weak_password': 'رمز عبور ضعیف است (حداقل ۸ کاراکتر)',
  'invalid_email': 'ایمیل معتبر نیست',
  'invalid_otp': 'کد وارد شده اشتباه است',
  'otp_expired': 'کد منقضی شده است، دوباره درخواست دهید',
  'otp_attempts_exceeded': 'تعداد تلاش‌ها زیاد بود، کد جدید بگیرید',
  'user_not_found': 'حسابی با این ایمیل پیدا نشد',
  'already_favorited': 'این آهنگ در علاقه‌مندی‌هاست',
};

class Api {
  Api._() {
    // Logger first, so it also records the 401 that triggers a refresh.
    dio.interceptors.addAll([NetLogInterceptor(), _AuthInterceptor(this)]);
    plain.interceptors.add(NetLogInterceptor());
  }
  static final instance = Api._();

  static final _options = BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 20),
    contentType: Headers.jsonContentType,
  );
  final dio = Dio(_options);

  /// Used by the auth interceptor for refresh/retry, so those calls don't
  /// wait in the queued interceptor that is handling them.
  final plain = Dio(_options);

  Future<T> _call<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  static ApiException _toApiException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        ServerConnection.instance.lost();
        return ApiException('timeout', 'پاسخی از سرور دریافت نشد');
      case DioExceptionType.connectionError:
        ServerConnection.instance.lost();
        return ApiException('offline', 'اتصال به اینترنت برقرار نیست');
      default:
        final data = e.response?.data;
        final err = data is Map ? data['error'] : null;
        if (err is Map) {
          final code = '${err['code']}';
          return ApiException(code, _messages[code] ?? '${err['message']}');
        }
        if (e.response?.statusCode == 429) {
          return ApiException('rate_limited', 'لطفاً کمی صبر کنید و دوباره تلاش کنید');
        }
        return ApiException('unknown', 'خطای ناشناخته (${e.response?.statusCode ?? '-'})');
    }
  }

  // ---- Auth ----
  Future<void> register(String email, String username, String password) =>
      _call(() => dio.post('/auth/register', data: {'email': email, 'username': username, 'password': password}));

  Future<void> requestOtp(String email) => _call(() => dio.post('/auth/otp/request', data: {'email': email}));

  Future<void> verifyOtp(String email, String code) =>
      _call(() => dio.post('/auth/otp/verify', data: {'email': email, 'code': code}));

  Future<void> login(String email, String password) => _call(() async {
    final r = await dio.post('/auth/login', data: {'email': email, 'password': password});
    await Session.instance.save(r.data['access'], r.data['refresh']);
  });

  Future<void> requestPasswordReset(String email) =>
      _call(() => dio.post('/auth/password/reset/request', data: {'email': email}));

  Future<void> confirmPasswordReset(String email, String code, String password) => _call(
    () => dio.post('/auth/password/reset/confirm', data: {'email': email, 'code': code, 'new_password': password}),
  );

  Future<void> logout() async {
    try {
      await dio.post('/auth/logout', data: {'refresh': Session.instance.refresh});
    } catch (_) {
      // Logging out locally must work even when offline.
    }
    await Session.instance.clear();
  }

  Future<User> me() => _call(() async => User.fromJson((await dio.get('/users/me')).data));

  // ---- Tracks ----
  Future<List<Track>> tracks({String? q, String? ordering, int pageSize = 50}) => _call(() async {
    final r = await dio.get(
      '/tracks',
      // An uncached search makes the server fetch from its upstream catalog, which can take a while.
      options: Options(receiveTimeout: const Duration(seconds: 90)),
      queryParameters: {if (q != null && q.isNotEmpty) 'q': q, 'ordering': ?ordering, 'page_size': pageSize},
    );
    return [for (final t in r.data['results']) Track.fromJson(t)];
  });

  Future<List<Track>> featured() => _call(() async {
    final r = await dio.get('/tracks/featured');
    return [for (final t in r.data['results']) Track.fromJson(t)];
  });

  /// Asks for the first 2 bytes of a track so the network log shows the
  /// server's 206 Partial Content answer (the audio itself is streamed by
  /// just_audio, which uses the same Range requests).
  /// Smallest real request, used to check the server is reachable again.
  Future<void> ping() => plain.get('/tracks/featured');

  Future<void> probeStream(Track t) => dio
      .get(
        t.streamUrl,
        options: Options(headers: {'Range': 'bytes=0-1'}, responseType: ResponseType.bytes),
      )
      .then((_) {}, onError: (_) {});

  // ---- Favorites ----
  Future<List<Track>> favorites() => _call(() async {
    final r = await dio.get('/favorites', queryParameters: {'page_size': 50});
    return [for (final t in r.data['results']) Track.fromJson(t)..isFavorite = true];
  });

  Future<void> addFavorite(String trackId) => _call(() => dio.post('/favorites', data: {'track_id': trackId}));

  Future<void> removeFavorite(String trackId) => _call(() => dio.delete('/favorites/$trackId'));

  // ---- Playlists ----
  Future<List<Playlist>> playlists() => _call(() async {
    final r = await dio.get('/playlists');
    return [for (final p in r.data['results']) Playlist.fromJson(p)];
  });

  Future<Playlist> playlist(int id) => _call(() async => Playlist.fromJson((await dio.get('/playlists/$id')).data));

  Future<void> createPlaylist(String name, String description) =>
      _call(() => dio.post('/playlists', data: {'name': name, 'description': description}));

  Future<void> updatePlaylist(int id, String name, String description) =>
      _call(() => dio.patch('/playlists/$id', data: {'name': name, 'description': description}));

  Future<void> deletePlaylist(int id) => _call(() => dio.delete('/playlists/$id'));

  Future<void> addToPlaylist(int id, String trackId) =>
      _call(() => dio.post('/playlists/$id/tracks', data: {'track_id': trackId}));

  Future<void> removeFromPlaylist(int id, String trackId) => _call(() => dio.delete('/playlists/$id/tracks/$trackId'));
}

/// Attaches the access token and transparently refreshes it on 401.
/// Queued, so parallel 401s trigger only one refresh call.
class _AuthInterceptor extends QueuedInterceptor {
  _AuthInterceptor(this.api);
  final Api api;
  final session = Session.instance;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (session.access != null) options.headers['Authorization'] = 'Bearer ${session.access}';
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final req = err.requestOptions;
    if (err.response?.statusCode != 401 || req.path.startsWith('/auth/') || session.refresh == null) {
      return handler.next(err);
    }
    try {
      // Another queued request may have refreshed already.
      if (req.headers['Authorization'] == 'Bearer ${session.access}') {
        final r = await api.plain.post('/auth/token/refresh', data: {'refresh': session.refresh});
        await session.save(r.data['access'], r.data['refresh']);
      }
      req.headers['Authorization'] = 'Bearer ${session.access}';
      handler.resolve(await api.plain.fetch(req));
    } on DioException catch (e) {
      // Refresh token rejected: the session is really over.
      if (e.requestOptions.path == '/auth/token/refresh') await session.clear();
      handler.next(e);
    }
  }
}
