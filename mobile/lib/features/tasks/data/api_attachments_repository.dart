import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/features/tasks/data/attachments_repository.dart';
import 'package:tandem/features/tasks/data/models/attachment_view_model.dart';

class AttachmentsApiRepo implements AttachmentsRepository {
  AttachmentsApiRepo({Dio? dio}) : _dio = dio ?? ApiClient.getInstance().dio;

  final Dio _dio;

  @override
  Future<List<AttachmentView>> listAttachments(String taskId) async {
    final response = await guardApi(
      () => _dio.get<List<dynamic>>('/tasks/$taskId/attachments'),
    );
    return (response.data ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(AttachmentView.fromJson)
        .toList(growable: false);
  }

  @override
  Future<AttachmentView> uploadAttachment({
    required String taskId,
    required String filename,
    required Uint8List bytes,
  }) async {
    final form = FormData.fromMap(<String, dynamic>{
      'file': MultipartFile.fromBytes(bytes, filename: filename),
    });
    final response = await guardApi(
      () => _dio.post<Map<String, dynamic>>(
        '/tasks/$taskId/attachments',
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      ),
    );
    return AttachmentView.fromJson(response.data!);
  }

  @override
  Future<Uri> getDownloadUri(String attachmentId) async {
    final response = await guardApi(
      () => _dio.get<Map<String, dynamic>>(
        '/attachments/$attachmentId/download',
      ),
    );
    return Uri.parse(response.data!['download_url'] as String);
  }

  @override
  Future<void> deleteAttachment(String attachmentId) => guardApi(
        () => _dio.delete<void>('/attachments/$attachmentId'),
      );
}
