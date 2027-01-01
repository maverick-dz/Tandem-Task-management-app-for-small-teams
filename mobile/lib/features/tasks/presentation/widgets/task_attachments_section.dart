import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/state/load_state.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/features/tasks/data/models/attachment_view_model.dart';
import 'package:tandem/features/tasks/presentation/state/attachments_cubit.dart';
import 'package:url_launcher/url_launcher.dart';

class TaskAttachmentsSection extends StatefulWidget {
  const TaskAttachmentsSection({
    required this.cubit,
    required this.currentUserId,
    required this.canModerate,
    required this.enabled,
    super.key,
  });

  final AttachmentsCubit cubit;
  final String currentUserId;
  final bool canModerate;
  final bool enabled;

  @override
  State<TaskAttachmentsSection> createState() => _TaskAttachmentsSectionState();
}

class _TaskAttachmentsSectionState extends State<TaskAttachmentsSection> {
  static const int _maxFileBytes = 10 * 1024 * 1024;
  bool _uploading = false;
  String? _openingId;

  Future<void> _pickFile() async {
    if (!widget.enabled || _uploading) return;
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      withData: true,
    );
    if (result == null || !mounted) return;
    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null) {
      _message(context.l10n.tasks_attachmentNoBytes);
      return;
    }
    if (bytes.length > _maxFileBytes) {
      _message(context.l10n.tasks_attachmentTooLarge);
      return;
    }

    setState(() => _uploading = true);
    try {
      await widget.cubit.upload(filename: file.name, bytes: bytes);
      if (mounted) _message(context.l10n.tasks_attachmentUploaded);
    } on Object {
      if (mounted) _message(context.l10n.tasks_attachmentFailed);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _open(AttachmentView file) async {
    if (_openingId != null) return;
    setState(() => _openingId = file.id);
    try {
      final uri = await widget.cubit.downloadUri(file.id);
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) _message(context.l10n.tasks_attachmentFailed);
    } on Object {
      if (mounted) _message(context.l10n.tasks_attachmentFailed);
    } finally {
      if (mounted) setState(() => _openingId = null);
    }
  }

  Future<void> _delete(AttachmentView file) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.tasks_attachmentDelete),
        content: Text(context.l10n.tasks_attachmentDeleteConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.l10n.common_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.l10n.tasks_attachmentDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.cubit.delete(file.id);
    } on Object {
      if (mounted) _message(context.l10n.tasks_attachmentFailed);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _sizeLabel(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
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
                  child: AppText(l10n.tasks_attachmentsTitle, style: type.label()),
                ),
                Icon(Icons.attach_file_rounded, size: 18, color: AppColors.muted),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            BlocBuilder<AttachmentsCubit, LoadState<List<AttachmentView>>>(
              bloc: widget.cubit,
              builder: (context, state) => state.when(
                data: (files) => files.isEmpty
                    ? Text(l10n.tasks_attachmentsEmpty, style: type.caption())
                    : Column(
                        children: <Widget>[
                          for (var index = 0; index < files.length; index++) ...<Widget>[
                            if (index > 0)
                              const Divider(height: AppSpacing.md, color: AppColors.rule),
                            _AttachmentTile(
                              file: files[index],
                              currentUserId: widget.currentUserId,
                              canModerate: widget.canModerate,
                              isOpening: _openingId == files[index].id,
                              sizeLabel: _sizeLabel(files[index].sizeBytes),
                              onOpen: () => _open(files[index]),
                              onDelete: () => _delete(files[index]),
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
                error: (_) => Text(l10n.tasks_attachmentFailed, style: type.caption()),
                skipLoadingOnReload: true,
                skipError: true,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: widget.enabled && !_uploading ? _pickFile : null,
              icon: _uploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_file_outlined),
              label: Text(
                _uploading ? l10n.tasks_attachmentUploading : l10n.tasks_attachmentAdd,
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accentDeep,
                side: const BorderSide(color: AppColors.rule),
                minimumSize: const Size.fromHeight(AppSpacing.minTap),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.file,
    required this.currentUserId,
    required this.canModerate,
    required this.isOpening,
    required this.sizeLabel,
    required this.onOpen,
    required this.onDelete,
  });

  final AttachmentView file;
  final String currentUserId;
  final bool canModerate;
  final bool isOpening;
  final String sizeLabel;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final canDelete = file.uploadedById == currentUserId || canModerate;
    return Row(
      children: <Widget>[
        const Icon(Icons.insert_drive_file_outlined, color: AppColors.accentDeep),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                file.filename,
                style: type.bodyMedium(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text('$sizeLabel · ${file.uploadedByName}', style: type.caption()),
            ],
          ),
        ),
        IconButton(
          tooltip: context.l10n.tasks_attachmentOpen,
          onPressed: isOpening ? null : onOpen,
          icon: isOpening
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download_outlined),
        ),
        if (canDelete)
          IconButton(
            tooltip: context.l10n.tasks_attachmentDelete,
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
          ),
      ],
    );
  }
}
