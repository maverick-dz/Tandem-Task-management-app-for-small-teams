import 'dart:async';
import 'dart:typed_data';

import 'package:tandem/core/state/load_cubit.dart';
import 'package:tandem/core/state/load_state.dart';
import 'package:tandem/features/tasks/data/attachments_repository.dart';
import 'package:tandem/features/tasks/data/models/attachment_view_model.dart';

class AttachmentsCubit extends LoadCubit<List<AttachmentView>> {
  AttachmentsCubit({
    required AttachmentsRepository repository,
    required this.taskId,
  }) : _repository = repository {
    unawaited(load());
  }

  final AttachmentsRepository _repository;
  final String taskId;

  @override
  Future<List<AttachmentView>> fetch() => _repository.listAttachments(taskId);

  Future<void> upload({required String filename, required Uint8List bytes}) async {
    final created = await _repository.uploadAttachment(
      taskId: taskId,
      filename: filename,
      bytes: bytes,
    );
    if (isClosed) return;
    final current = state.value ?? const <AttachmentView>[];
    emit(LoadState<List<AttachmentView>>.data(<AttachmentView>[...current, created]));
  }

  Future<Uri> downloadUri(String attachmentId) =>
      _repository.getDownloadUri(attachmentId);

  Future<void> delete(String attachmentId) async {
    await _repository.deleteAttachment(attachmentId);
    if (isClosed) return;
    final current = state.value ?? const <AttachmentView>[];
    emit(LoadState<List<AttachmentView>>.data(
      current.where((file) => file.id != attachmentId).toList(),
    ));
  }
}
