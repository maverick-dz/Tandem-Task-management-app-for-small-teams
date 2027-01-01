class CommentView {
  const CommentView({
    required this.id,
    required this.taskId,
    required this.userId,
    required this.authorName,
    required this.body,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String taskId;
  final String userId;
  final String authorName;
  final String body;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory CommentView.fromJson(Map<String, dynamic> json) => CommentView(
        id: json['id'] as String,
        taskId: json['task_id'] as String,
        userId: json['user_id'] as String,
        authorName: json['author_name'] as String? ?? '',
        body: json['body'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );
}
