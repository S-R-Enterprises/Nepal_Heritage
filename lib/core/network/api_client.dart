import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env.dart';
import '../storage/app_preferences.dart';
import 'api_exception.dart';

final firebaseReadyProvider = Provider<bool>((ref) => false);

class AuthTokenInterceptor extends Interceptor {
  AuthTokenInterceptor(this._ref);

  final Ref _ref;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final language =
        _ref.read(sharedPreferencesProvider).getString('language') ?? 'en';
    options.headers['Accept-Language'] = language;

    if (_ref.read(firebaseReadyProvider)) {
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          final token = await user.getIdToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        }
      } catch (_) {
        // The API will return 401 and the app will fall back to sign-in.
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401 && _ref.read(firebaseReadyProvider)) {
      FirebaseAuth.instance.signOut().catchError((_) {});
    }
    handler.next(err);
  }
}

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: Env.apiBaseUrl,
      // Render's free tier sleeps when idle; a wake-up can take ~30-60s.
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 30),
      headers: const {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(AuthTokenInterceptor(ref));
  ref.onDispose(dio.close);
  return dio;
});

class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _request(() => _dio.get<dynamic>(path, queryParameters: query));

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => _request(
    () => _dio.post<dynamic>(
      path,
      data: body,
      options: headers == null ? null : Options(headers: headers),
    ),
  );

  Future<dynamic> patch(String path, {Object? body}) =>
      _request(() => _dio.patch<dynamic>(path, data: body));

  Future<dynamic> delete(String path) =>
      _request(() => _dio.delete<dynamic>(path));

  Future<void> uploadBytes(
    String url,
    List<int> bytes,
    String contentType,
  ) async {
    final client = Dio();
    try {
      await client.put<void>(
        url,
        data: bytes,
        options: Options(
          headers: {'Content-Type': contentType},
          contentType: contentType,
        ),
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    } finally {
      client.close();
    }
  }

  Future<dynamic> _request(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      return response.data;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(dioProvider)),
);
