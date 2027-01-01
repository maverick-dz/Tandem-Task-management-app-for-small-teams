class AttachmentView {
  const AttachmentView({
    required this.id,
    required this.taskId,
    required this.filename,
    required this.contentType,
    required this.sizeBytes,
    required this.createdAt,
    this.uploadedById,
    this.uploadedByName = '',
  });

  final String id;
  final String taskId;
  final String? uploadedById;
  final String uploadedByName;
  final String filename;
  final String contentType;
  final int sizeBytes;
  final DateTime createdAt;

  factory AttachmentView.fromJson(Map<String, dynamic> json) => AttachmentView(
        id: json['id'] as String,
        taskId: json['task_id'] as String,
        uploadedById: json['uploaded_by_id'] as String?,
        uploadedByName: json['uploaded_by_name'] as String? ?? '',
        filename: json['filename'] as String,
        contentType: json['content_type'] as String? ?? 'application/octet-stream',
        sizeBytes: (json['size_bytes'] as num).toInt(),
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
