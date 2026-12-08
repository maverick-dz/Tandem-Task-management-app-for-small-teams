import 'package:dio/dio.dart';
import 'package:tandem/core/data/dto/user_dto.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/features/settings/data/profile_repository.dart';

/// Remote-only [ProfileRepository] backed by the FastAPI backend via [Dio].
class ProfileApiRepo implements ProfileRepository {
  ProfileApiRepo({Dio? dio}) : _dio = dio ?? ApiClient.getInstance().dio;

  final Dio _dio;

  @override
  Future<CurrentUser> getMe() async {
    final response = await guardApi(
      () => _dio.get<Map<String, dynamic>>('/users/me'),
    );
    return UserDto.fromJson(response.data!).toDomain();
  }

  @override
  Future<CurrentUser> updateProfile({String? fullName, String? email}) async {
    final response = await guardApi(
      () => _dio.patch<Map<String, dynamic>>(
        '/users/me',
        data: <String, String>{
          'full_name': ?fullName,
          'email': ?email,
        },
      ),
    );
    return UserDto.fromJson(response.data!).toDomain();
  }

  @override
  Future<void> setLanguage(String code) => guardApi(
    () => _dio.put<void>(
      '/users/me/language',
      data: <String, String>{'language': code},
    ),
  );

  @override
  Future<void> recordConsent(String policyVersion) => guardApi(
    () => _dio.post<void>(
      '/users/me/consent',
      data: <String, String>{'policy_version': policyVersion},
    ),
  );

  @override
  Future<String> policyVersion() async {
    final response = await guardApi(
      () => _dio.get<Map<String, dynamic>>('/users/policy-version'),
    );
    return response.data!['policy_version'] as String;
  }

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) => guardApi(
    () => _dio.put<void>(
      '/notifications/device-tokens',
      data: <String, String>{'token': token, 'platform': platform},
    ),
  );

  @override
  Future<void> unregisterDeviceToken({required String token}) => guardApi(
    () => _dio.delete<void>(
      '/notifications/device-tokens',
      data: <String, String>{'token': token},
    ),
  );
}
