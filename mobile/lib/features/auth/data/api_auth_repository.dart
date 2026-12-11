import 'package:dio/dio.dart';
import 'package:tandem/core/data/dto/user_dto.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/storage/token_storage.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/features/auth/data/models/reset_status.dart';

/// Remote-only [AuthRepository] backed by the FastAPI backend via [Dio].
class AuthApiRepo implements AuthRepository {
  AuthApiRepo({Dio? dio, TokenStorage? tokenStorage})
    : _dio = dio ?? ApiClient.getInstance().dio,
      _tokenStorage = tokenStorage ?? ApiClient.getInstance().tokenStorage;

  final Dio _dio;
  final TokenStorage _tokenStorage;

  @override
  Future<CurrentUser> signIn({
    required String email,
    required String password,
  }) async {
    final response = await guardApi(
      () => _dio.post<Map<String, dynamic>>(
        '/auth/sign-in',
        data: <String, dynamic>{'email': email.trim(), 'password': password},
        options: Options(
          extra: <String, Object?>{AuthInterceptor.skipRedirect: true},
        ),
      ),
    );
    final data = response.data!;
    final token = data['access_token'] as String?;
    if (token != null && token.isNotEmpty) {
      await _tokenStorage.write(token);
    }
    return UserDto.fromJson(data['user'] as Map<String, dynamic>).toDomain();
  }

  @override
  Future<CurrentUser> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await guardApi(
      () => _dio.post<Map<String, dynamic>>(
        '/auth/sign-up',
        data: <String, dynamic>{
          'full_name': fullName.trim(),
          'email': email.trim(),
          'password': password,
        },
        options: Options(
          extra: <String, Object?>{AuthInterceptor.skipRedirect: true},
        ),
      ),
    );
    final data = response.data!;
    final token = data['access_token'] as String?;
    if (token != null && token.isNotEmpty) {
      await _tokenStorage.write(token);
    }
    return UserDto.fromJson(data['user'] as Map<String, dynamic>).toDomain();
  }

  @override
  Future<void> signOut() => _tokenStorage.clear();

  @override
  Future<void> requestPasswordReset(String email) => guardApi(
    () => _dio.post<void>(
      '/auth/password-reset/request',
      data: <String, dynamic>{'email': email.trim()},
    ),
  );
  @override
  Future<void> deleteAccount() async {
    await guardApi(() => _dio.delete<void>('/users/me'));
    await _tokenStorage.clear();
  }

  @override
  Future<ResetStatus> resetStatus({String? token}) async {
    if (token == null || token.trim().isEmpty) {
      return ResetStatus.none;
    }
    final response = await guardApi(
      () => _dio.get<Map<String, dynamic>>(
        '/auth/password-reset/status',
        queryParameters: <String, dynamic>{'token': token.trim()},
      ),
    );
    final raw = response.data?['status'];
    if (raw is String) {
      for (final s in ResetStatus.values) {
        if (s.name == raw) return s;
      }
    }
    return ResetStatus.none;
  }

  @override
  Future<void> completePasswordReset(String newPassword, {String? token}) =>
      guardApi(
        () => _dio.post<void>(
          '/auth/password-reset/complete',
          data: <String, dynamic>{
            if (token != null) 'token': token.trim(),
            'new_password': newPassword,
          },
        ),
      );
  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => guardApi(
    () => _dio.put<void>(
      '/users/me/password',
      data: <String, dynamic>{
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    ),
  );
}
