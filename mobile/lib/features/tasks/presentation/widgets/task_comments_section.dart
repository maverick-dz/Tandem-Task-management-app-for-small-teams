import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/state/load_state.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/features/tasks/data/models/comment_view_model.dart';
import 'package:tandem/features/tasks/presentation/state/comments_cubit.dart';

class TaskCommentsSection extends StatefulWidget {
  const TaskCommentsSection({
    required this.cubit,
    required this.currentUserId,
    required this.canModerate,
    required this.enabled,
    super.key,
  });

  final CommentsCubit cubit;
  final String currentUserId;
  final bool canModerate;
  final bool enabled;

  @override
  State<TaskCommentsSection> createState() => _TaskCommentsSectionState();
}

class _TaskCommentsSectionState extends State<TaskCommentsSection> {
  final TextEditingController _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _sending || !widget.enabled) return;
    setState(() => _sending = true);
    try {
      await widget.cubit.add(body);
      _controller.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.tasks_commentAdded)),
        );
      }
    } on Object {
      if (mounted) _showError(context.l10n.tasks_commentFailed);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _edit(CommentView comment) async {
    final controller = TextEditingController(text: comment.body);
    final body = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.tasks_commentEdit),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          maxLength: 4000,
          textCapitalization: TextCapitalization.sentences,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(context.l10n.common_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(context.l10n.common_save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (body == null || body.trim().isEmpty || !mounted) return;
    try {
      await widget.cubit.update(comment.id, body);
    } on Object {
      if (mounted) _showError(context.l10n.tasks_commentFailed);
    }
  }

  Future<void> _delete(CommentView comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.tasks_commentDelete),
        content: Text(context.l10n.tasks_commentDeleteConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.l10n.common_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.l10n.tasks_commentDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.cubit.delete(comment.id);
    } on Object {
      if (mounted) _showError(context.l10n.tasks_commentFailed);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.light,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.rule),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: AppText(l10n.tasks_commentsTitle, style: type.label()),
                ),
                Icon(Icons.chat_bubble_outline, size: 18, color: AppColors.muted),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            BlocBuilder<CommentsCubit, LoadState<List<CommentView>>>(
              bloc: widget.cubit,
              builder: (context, state) => state.when(
                data: (comments) => comments.isEmpty
                    ? Text(l10n.tasks_commentsEmpty, style: type.caption())
                    : Column(
                        children: <Widget>[
                          for (var index = 0; index < comments.length; index++) ...<Widget>[
                            if (index > 0)
                              const Divider(height: AppSpacing.md, color: AppColors.rule),
                            _CommentTile(
                              comment: comments[index],
                              currentUserId: widget.currentUserId,
                              canModerate: widget.canModerate,
                              onEdit: () => _edit(comments[index]),
                              onDelete: () => _delete(comments[index]),
                            ),
                          ],
                        ],
                      ),
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.sm),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
                error: (_) => Text(l10n.tasks_commentFailed, style: type.caption()),
                skipLoadingOnReload: true,
                skipError: true,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _controller,
              enabled: widget.enabled && !_sending,
              minLines: 1,
              maxLines: 4,
              maxLength: 4000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: l10n.tasks_commentHint,
                filled: true,
                fillColor: AppColors.paper,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.rule),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.rule),
                ),
                suffixIcon: IconButton(
                  tooltip: l10n.tasks_commentSend,
                  onPressed: widget.enabled && !_sending ? _send : null,
                  icon: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ),
              onSubmitted: (_) => _send(),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.currentUserId,
    required this.canModerate,
    required this.onEdit,
    required this.onDelete,
  });

  final CommentView comment;
  final String currentUserId;
  final bool canModerate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final isAuthor = comment.userId == currentUserId;
    final date = DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    ).add_jm().format(comment.createdAt.toLocal());
    final canEdit = isAuthor;
    final canDelete = isAuthor || canModerate;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CircleAvatar(
          radius: 17,
          backgroundColor: AppColors.paper2,
          foregroundColor: AppColors.accentDeep,
          child: Text(
            comment.authorName.trim().isEmpty
                ? '?'
                : String.fromCharCode(comment.authorName.trim().runes.first),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(comment.authorName, style: type.bodyMedium()),
                  ),
                  Text(date, style: type.caption()),
                ],
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(comment.body, style: type.body()),
            ],
          ),
        ),
        if (canEdit || canDelete)
          PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            iconSize: 18,
            tooltip: context.l10n.common_close,
            onSelected: (value) {
              if (value == 'edit') onEdit();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (_) => <PopupMenuEntry<String>>[
              if (canEdit)
                PopupMenuItem<String>(
                  value: 'edit',
                  child: Text(context.l10n.tasks_commentEdit),
                ),
              if (canDelete)
                PopupMenuItem<String>(
                  value: 'delete',
                  child: Text(context.l10n.tasks_commentDelete),
                ),
            ],
          ),
      ],
    );
  }
}
