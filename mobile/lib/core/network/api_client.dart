import 'dart:async';

import 'package:dio/dio.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/unauthorized_signal.dart';
import 'package:tandem/core/storage/token_storage.dart';

/// The FastAPI base URL. `10.0.2.2` is the host computer seen from the Android
/// emulator. Override with `--dart-define=API_BASE_URL=https://...`.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000/api/v1',
);

/// Shared HTTP client singleton wrapping [Dio].
class ApiClient {
  ApiClient({
    Dio? dio,
    TokenStorage? tokenStorage,
    UnauthorizedSignal? unauthorizedSignal,
    String baseUrl = apiBaseUrl,
  }) : tokenStorage = tokenStorage ?? SecureTokenStorage(),
       unauthorizedSignal = unauthorizedSignal ?? UnauthorizedSignal() {
    this.dio =
        dio ??
        buildAppDio(
          tokenStorage: this.tokenStorage,
          unauthorizedSignal: this.unauthorizedSignal,
          baseUrl: baseUrl,
        );
  }

  static ApiClient? _instance;

  /// Returns the shared [ApiClient] singleton.
  static ApiClient getInstance() => _instance ??= ApiClient();

  /// Replaces the singleton for tests or custom composition.
  static void setInstance(ApiClient instance) {
    _instance = instance;
  }

  final TokenStorage tokenStorage;
  final UnauthorizedSignal unauthorizedSignal;
  late final Dio dio;
}

/// Builds the configured [Dio] client with [AuthInterceptor].
Dio buildAppDio({
  required TokenStorage tokenStorage,
  required UnauthorizedSignal unauthorizedSignal,
  String baseUrl = apiBaseUrl,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      contentType: Headers.jsonContentType,
      headers: <String, String>{'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(
      readToken: tokenStorage.read,
      onUnauthorized: unauthorizedSignal.emit,
    ),
  );
  return dio;
}

/// Adds the bearer token, and tells the session when the server says 401.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.readToken, required this.onUnauthorized});

  final Future<String?> Function() readToken;
  final void Function() onUnauthorized;

  /// Set `extra: {AuthInterceptor.skipRedirect: true}` on sign-in calls, whose
  /// 401 means "wrong password", not "session expired".
  static const String skipRedirect = 'skipAuthRedirect';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await readToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final path = err.requestOptions.path;
    final isAuthEndpoint =
        path.endsWith('/auth/sign-in') || path.endsWith('/auth/sign-up');
    final expired =
        err.response?.statusCode == 401 &&
        !isAuthEndpoint &&
        err.requestOptions.extra[skipRedirect] != true;
    if (expired) onUnauthorized();
    handler.next(err);
  }
}

ApiError apiErrorFromDio(DioException error) {
  final response = error.response;
  if (response == null) return const ApiError.network(); // offline, timeout
  return ApiError.fromResponse(response.statusCode, response.data);
}

/// Runs a request and turns every Dio failure into an [ApiError].
Future<T> guardApi<T>(Future<T> Function() run) async {
  try {
    return await run();
  } on DioException catch (error) {
    throw apiErrorFromDio(error);
  }
}
