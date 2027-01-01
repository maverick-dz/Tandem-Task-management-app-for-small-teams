import 'dart:typed_data';

import 'package:tandem/features/tasks/data/models/attachment_view_model.dart';

abstract interface class AttachmentsRepository {
  Future<List<AttachmentView>> listAttachments(String taskId);
  Future<AttachmentView> uploadAttachment({
    required String taskId,
    required String filename,
    required Uint8List bytes,
  });
  Future<Uri> getDownloadUri(String attachmentId);
  Future<void> deleteAttachment(String attachmentId);
}
