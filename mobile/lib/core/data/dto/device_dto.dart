import 'package:tandem/core/data/dto/dto_parsers.dart';

/// DTO mirroring the Neon `devices` row and the API `DeviceTokenIn` payload.
///
/// Reads API `token` first, falling back to Neon `push_token`.
class DeviceDto {
  const DeviceDto({
    required this.platform,
    this.id,
    this.userId,
    this.pushToken,
    this.deviceName,
  });

  factory DeviceDto.fromJson(Map<String, dynamic> json) {
    final rawPlatform = json['platform'];
    final platform = rawPlatform == 'ios' ? 'ios' : 'android';
    return DeviceDto(
      id: json['id'] as String?,
      userId: json['user_id'] as String?,
      platform: platform,
      pushToken: readString(json, 'token', 'push_token'),
      deviceName: json['device_name'] as String?,
    );
  }

  final String? id;
  final String? userId;
  final String platform;
  final String? pushToken;
  final String? deviceName;

  Map<String, dynamic> toJson() => <String, dynamic>{
    if (id != null) 'id': id,
    if (userId != null) 'user_id': userId,
    'platform': platform,
    if (pushToken != null) 'token': pushToken,
    if (deviceName != null) 'device_name': deviceName,
  };
}
