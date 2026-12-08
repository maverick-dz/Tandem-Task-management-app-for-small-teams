import 'dart:async';

import 'package:dio/dio.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/core/state/load_cubit.dart';
import 'package:tandem/features/settings/data/profile_repository.dart';

/// The signed-in person, from `GET /users/me`.
class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.language,
    this.consentVersion,
  });

  factory CurrentUser.fromJson(Map<String, dynamic> json) {
    final consent = json['consent'];
    return CurrentUser(
      id: json['id'] as String,
      email: json['email'] as String,
      fullName: json['full_name'] as String,
      language: json['language'] as String,
      consentVersion: consent is Map<String, dynamic>
          ? consent['policy_version'] as String?
          : null,
    );
  }

  final String id;
  final String email;
  final String fullName;
  final String language;

  /// Version of the privacy policy the person accepted, or null.
  final String? consentVersion;

  String get initial => fullName.trim().isEmpty
      ? '?'
      : String.fromCharCode(fullName.trim().runes.first);
}

class CurrentUserCubit extends LoadCubit<CurrentUser> {
  CurrentUserCubit({
    required AuthCubit authCubit,
    this.profileRepository,
    this.dio,
  }) : _lastUserId = authCubit.state.user?.id {
    track(
      authCubit.stream.listen((auth) {
        final nextUserId = auth.user?.id;
        if (nextUserId == _lastUserId) return;
        _lastUserId = nextUserId;
        if (!isClosed) unawaited(restart());
      }),
    );
    unawaited(load());
  }

  final ProfileRepository? profileRepository;
  final Dio? dio;
  String? _lastUserId;

  @override
  Future<CurrentUser> fetch() async {
    final repo = profileRepository;
    if (repo != null) return repo.getMe();
    final client = dio;
    if (client != null) {
      final response = await guardApi(
        () => client.get<Map<String, dynamic>>('/users/me'),
      );
      return CurrentUser.fromJson(response.data!);
    }
    return ProfileRepository.getInstance().getMe();
  }
}
